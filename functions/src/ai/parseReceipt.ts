import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue, Firestore } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";
import { ALLOWED_EXPENSE_CATEGORIES, ParseReceiptInputSchema } from "../shared/validators";
import { logger } from "../shared/logger";
import {
  idempotencyKey,
  isIdempotencyKeyProcessed,
  markIdempotencyKey,
} from "../shared/idempotency";
import {
  SECURE_CALLABLE_OPTIONS,
  enforceRateLimit,
  parseInput,
  requireAuthUid,
} from "../shared/security";
import { callGeminiJson } from "./geminiClient";

const db = (): Firestore => getFirestore();

const MAX_RECEIPT_BYTES = 5 * 1024 * 1024;

const CATEGORY_ALIASES: Record<string, (typeof ALLOWED_EXPENSE_CATEGORIES)[number]> = {
  food: "groceries",
  grocery: "groceries",
  groceries: "groceries",
  epicerie: "groceries",
  alimentation: "groceries",
  courses: "groceries",
  restaurant: "restaurants",
  restaurants: "restaurants",
  resto: "restaurants",
  rent: "rent",
  loyer: "rent",
  internet: "internet",
  energy: "energy",
  energie: "energy",
  electricity: "energy",
  electricite: "energy",
  phone: "phone",
  telephone: "phone",
  transport: "transport",
  shopping: "shopping",
  magasin: "shopping",
  family: "family",
  famille: "family",
};

export interface ReceiptReading {
  isReceipt: boolean;
  amountCents: number | null;
  currency: string | null;
  category: (typeof ALLOWED_EXPENSE_CATEGORIES)[number] | null;
  merchant: string | null;
  date: string | null;
  confidence: number;
}

/**
 * Best-effort reading of a model payload. A missing or odd field becomes null
 * instead of failing the whole scan: the app already has a screen for that.
 */
export function interpretReceiptModelJson(raw: unknown): ReceiptReading {
  const record = raw && typeof raw === "object" ? (raw as Record<string, unknown>) : {};
  const amountCents = readCents(record.amountCents ?? record.totalCents ?? record.total);
  const merchant = readMerchant(record.merchant ?? record.store);
  const date = readDate(record.date);
  const currency = readCurrency(record.currency);
  const category = readCategory(record.category ?? record.suggestedCategory);
  const confidence = readConfidence(record.confidence);
  const explicitReceipt = record.isReceipt;
  const isReceipt =
    explicitReceipt === false
      ? false
      : explicitReceipt === true || amountCents !== null || merchant !== null;
  return { isReceipt, amountCents, currency, category, merchant, date, confidence };
}

function readCents(value: unknown): number | null {
  if (typeof value === "number" && Number.isFinite(value)) {
    const cents = Number.isInteger(value) ? value : Math.round(value * 100);
    return cents > 0 && cents < 10_000_000 ? cents : null;
  }
  if (typeof value !== "string") return null;
  const cleaned = value.trim().replace(/\s/g, "").replace(/[$€£]/g, "");
  if (!cleaned) return null;
  const normalized =
    cleaned.includes(",") && !cleaned.includes(".")
      ? cleaned.replace(",", ".")
      : cleaned.replace(/,/g, "");
  const amount = Number(normalized);
  if (!Number.isFinite(amount)) return null;
  const cents = Number.isInteger(amount) ? amount : Math.round(amount * 100);
  return cents > 0 && cents < 10_000_000 ? cents : null;
}

function readMerchant(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim().replace(/\s+/g, " ");
  if (!trimmed) return null;
  return trimmed.length <= 60 ? trimmed : trimmed.slice(0, 60);
}

function readDate(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const text = value.trim();
  const iso = text.match(/^(\d{4})-(\d{2})-(\d{2})/);
  if (iso) {
    return validIsoDate(`${iso[1]}-${iso[2]}-${iso[3]}`);
  }
  const dmy = text.match(/^(\d{1,2})[/. -](\d{1,2})[/. -](\d{4})$/);
  if (!dmy) return null;
  return validIsoDate(
    `${dmy[3]}-${dmy[2].padStart(2, "0")}-${dmy[1].padStart(2, "0")}`
  );
}

function validIsoDate(value: string): string | null {
  const match = value.match(/^(\d{4})-(\d{2})-(\d{2})$/);
  if (!match) return null;
  const month = Number(match[2]);
  const day = Number(match[3]);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  return value;
}

function readCurrency(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const code = value.trim().toUpperCase();
  return /^[A-Z]{3}$/.test(code) ? code : null;
}

function readCategory(value: unknown): ReceiptReading["category"] {
  if (typeof value !== "string") return null;
  const key = value
    .trim()
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "");
  if ((ALLOWED_EXPENSE_CATEGORIES as readonly string[]).includes(key)) {
    return key as ReceiptReading["category"];
  }
  return CATEGORY_ALIASES[key] ?? null;
}

function readConfidence(value: unknown): number {
  if (typeof value !== "number" || !Number.isFinite(value)) return 0;
  return Math.min(1, Math.max(0, value));
}

function imageMimeType(bytes: Buffer, declared: string): string {
  if (bytes.length >= 8 && bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47) {
    return "image/png";
  }
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8) {
    return "image/jpeg";
  }
  if (
    bytes.length >= 12 &&
    bytes.toString("ascii", 0, 4) === "RIFF" &&
    bytes.toString("ascii", 8, 12) === "WEBP"
  ) {
    return "image/webp";
  }
  if (bytes.length >= 12) {
    const brand = bytes.toString("ascii", 4, 12).toLowerCase();
    if (brand.includes("heic") || brand.includes("heif") || brand.includes("mif1")) {
      return "image/heic";
    }
  }
  return declared === "image/png" ? "image/png" : "image/jpeg";
}

/**
 * Callable: server-side receipt parsing via Gemini Vision.
 * Enforces App Check, ownership of Storage path, 5 MB file limit, daily quota,
 * and strict Zod validation of the model output.
 */
export const parseReceipt = onCall(
  {
    ...SECURE_CALLABLE_OPTIONS,
    timeoutSeconds: 60,
  },
  async (request) => {
    const uid = requireAuthUid(request);
    const { storagePath } = parseInput(ParseReceiptInputSchema, request.data);

    if (!storagePath.startsWith(`receipts/${uid}/`)) {
      throw new HttpsError("permission-denied", "Cannot access another user's receipt.");
    }

    // README §3.4: free quota 5 scans/day (Remote Config later; server enforces the cap).
    const maxScansPerDay = Number(process.env.SCAN_QUOTA_PER_DAY ?? 5);
    await enforceRateLimit({
      uid,
      action: "parseReceipt",
      maxRequests: Number.isFinite(maxScansPerDay) && maxScansPerDay > 0 ? maxScansPerDay : 5,
      windowMs: 24 * 60 * 60 * 1000,
    });

    const ikey = idempotencyKey("parseReceipt", uid, storagePath);
    // Mark only after a successful parse so a mid-call failure can be retried.
    if (await isIdempotencyKeyProcessed(ikey)) {
      logger.info("parseReceipt: duplicate request", { uid });
      throw new HttpsError("already-exists", "Receipt already processed.");
    }

    const file = getStorage().bucket().file(storagePath);
    const [exists] = await file.exists();
    if (!exists) {
      throw new HttpsError("not-found", "Receipt image not found.");
    }

    const [metadata] = await file.getMetadata();
    const byteSize = Number(metadata.size ?? 0);
    if (byteSize <= 0 || byteSize > MAX_RECEIPT_BYTES) {
      throw new HttpsError("invalid-argument", "Receipt image exceeds maximum allowed size.");
    }

    const [imageBuffer] = await file.download();
    const mimeType = imageMimeType(imageBuffer, metadata.contentType ?? "");
    const base64Image = imageBuffer.toString("base64");

    const result = await callGeminiVision(base64Image, mimeType);

    const fileName = storagePath.split("/").pop() ?? "unknown";
    const receiptId = fileName.replace(/\.[^.]+$/, "");
    await db().doc(`users/${uid}/receipts/${receiptId}`).set(
      {
        parsedAt: FieldValue.serverTimestamp(),
        parsedResult: result,
        storagePath,
        status: "parsed",
      },
      { merge: true }
    );

    await markIdempotencyKey(ikey, 60 * 60 * 1000);

    logger.info("parseReceipt completed", { uid, receiptId, category: result.category });
    return result;
  }
);

async function callGeminiVision(base64Image: string, mimeType: string): Promise<ReceiptReading> {
  const apiKey = process.env.GEMINI_API_KEY ?? "";
  if (!apiKey) {
    throw new HttpsError("failed-precondition", "Receipt reading is unavailable.");
  }

  const text = await callGeminiJson({
    apiKey,
    parts: [
      { inline_data: { mime_type: mimeType, data: base64Image } },
      {
        text: `Extract ONLY what is visible on this receipt. Never extract card numbers, addresses, or phone numbers.
Use null for any field you cannot read. If the image is not a receipt, set isReceipt to false and leave the other fields null.
1. isReceipt (boolean)
2. amountCents (final total in integer cents; a decimal amount is the total in major units)
3. currency (ISO 4217 3-letter code)
4. category (one of: ${ALLOWED_EXPENSE_CATEGORIES.join(", ")})
5. merchant (1-60 chars, no PII)
6. date (YYYY-MM-DD)
7. confidence (0.0-1.0)

Respond ONLY with valid JSON.`,
      },
    ],
    maxOutputTokens: 1024,
    contextLabel: "parseReceipt",
  });

  if (!text) {
    logger.warn("parseReceipt: empty model response");
    return interpretReceiptModelJson({});
  }

  const start = text.indexOf("{");
  const end = text.lastIndexOf("}");
  if (start < 0 || end <= start) {
    logger.warn("parseReceipt: model response had no JSON object");
    return interpretReceiptModelJson({});
  }

  try {
    return interpretReceiptModelJson(JSON.parse(text.slice(start, end + 1)));
  } catch {
    logger.warn("parseReceipt: model response was not JSON");
    return interpretReceiptModelJson({});
  }
}
