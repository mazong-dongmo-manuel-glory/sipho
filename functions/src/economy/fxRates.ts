import { onSchedule } from "firebase-functions/v2/scheduler";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { logger } from "../shared/logger";

export type FxLatestDoc = {
  base: string;
  rates: Record<string, number>;
  asOf: FirebaseFirestore.FieldValue | Date;
  source: string;
  updatedAt: FirebaseFirestore.FieldValue;
};

/** ECB reference rates via Frankfurter. No API key. Used when FX_FEED_URL is unset. */
export const DEFAULT_FX_FEED_URL = "https://api.frankfurter.app/latest?from=USD";

/** Parse a frankfurter / exchangerate-style JSON payload into base + rates. */
export function parseFxFeedPayload(raw: unknown): {
  base: string;
  rates: Record<string, number>;
  asOf: Date | null;
} | null {
  if (!raw || typeof raw !== "object") return null;
  const data = raw as Record<string, unknown>;
  const base = typeof data.base === "string" ? data.base.toUpperCase() : "";
  if (!base) return null;
  const rawRates = data.rates;
  if (!rawRates || typeof rawRates !== "object") return null;
  const rates: Record<string, number> = {};
  for (const [key, value] of Object.entries(rawRates as Record<string, unknown>)) {
    if (typeof value === "number" && Number.isFinite(value) && value > 0) {
      rates[key.toUpperCase()] = value;
    }
  }
  if (Object.keys(rates).length === 0) return null;
  const dateRaw = data.date ?? data.asOf;
  let asOf: Date | null = null;
  if (typeof dateRaw === "string") {
    const parsed = Date.parse(dateRaw);
    if (!Number.isNaN(parsed)) asOf = new Date(parsed);
  }
  return { base, rates, asOf };
}

/** Yahoo Finance spark quotes: 1 USD in each currency. Works for any ISO code Yahoo lists. */
export const YAHOO_FX_SPARK_URL = "https://query1.finance.yahoo.com/v7/finance/spark";

export const CORE_FX_CURRENCIES = [
  "EUR",
  "XAF",
  "XOF",
  "CAD",
  "GBP",
  "NGN",
  "JPY",
  "CNY",
  "INR",
  "BRL",
  "MAD",
  "ZAR",
  "CHF",
  "GHS",
  "KES",
];

export function yahooSparkUrl(currencies: string[]): string {
  const symbols = currencies
    .map((code) => code.trim().toUpperCase())
    .filter((code) => /^[A-Z]{3}$/.test(code) && code !== "USD")
    .map((code) => `USD${code}=X`);
  const params = new URLSearchParams({
    symbols: symbols.join(","),
    range: "1d",
    interval: "1d",
  });
  return `${YAHOO_FX_SPARK_URL}?${params.toString()}`;
}

/** Pull quote currencies and prices out of a Yahoo spark payload. Skips empty prices. */
export function parseYahooSpark(raw: unknown): {
  rates: Record<string, number>;
  asOf: Date | null;
} | null {
  if (!raw || typeof raw !== "object") return null;
  const result = (raw as { spark?: { result?: unknown } }).spark?.result;
  if (!Array.isArray(result)) return null;
  const rates: Record<string, number> = {};
  let asOf: Date | null = null;
  for (const row of result) {
    if (!row || typeof row !== "object") continue;
    const response = (row as { response?: unknown }).response;
    const first: unknown = Array.isArray(response) ? response[0] : null;
    const meta =
      first && typeof first === "object"
        ? (first as { meta?: Record<string, unknown> }).meta
        : undefined;
    if (!meta) continue;
    const currency = typeof meta.currency === "string" ? meta.currency.toUpperCase() : "";
    const price = meta.regularMarketPrice;
    if (!/^[A-Z]{3}$/.test(currency)) continue;
    if (typeof price !== "number" || !Number.isFinite(price) || price <= 0) continue;
    rates[currency] = price;
    if (typeof meta.regularMarketTime === "number" && meta.regularMarketTime > 1_500_000_000) {
      const stamp = new Date(meta.regularMarketTime * 1000);
      if (!asOf || stamp > asOf) asOf = stamp;
    }
  }
  if (Object.keys(rates).length === 0) return null;
  rates.USD = 1;
  return { rates, asOf };
}

/**
 * Yahoo Finance first, for any requested ISO currency. Frankfurter fills gaps
 * only when Yahoo has no price for that code. Never invents a rate.
 */
export async function writeUniversalFx(extraCurrencies: string[] = []): Promise<boolean> {
  const wanted = [
    ...new Set(
      [...CORE_FX_CURRENCIES, ...extraCurrencies]
        .map((code) => code.trim().toUpperCase())
        .filter((code) => /^[A-Z]{3}$/.test(code))
    ),
  ];
  const yahoo = await fetchYahooFx(wanted);
  const frankfurter = await fetchFrankfurter();
  const rates: Record<string, number> = {};
  let source = "";
  let asOf: Date | null = null;

  if (yahoo) {
    Object.assign(rates, yahoo.rates);
    source = "Yahoo Finance";
    asOf = yahoo.asOf;
  }
  if (frankfurter) {
    const missing = wanted.filter((code) => code !== "USD" && rates[code] === undefined);
    if (!yahoo) {
      Object.assign(rates, frankfurter.rates);
      source = "Frankfurter (ECB)";
      asOf = frankfurter.asOf;
    } else if (missing.some((code) => frankfurter.rates[code] !== undefined)) {
      for (const code of missing) {
        const rate = frankfurter.rates[code];
        if (rate !== undefined) rates[code] = rate;
      }
      source = "Yahoo Finance, Frankfurter (ECB)";
      asOf = asOf ?? frankfurter.asOf;
    }
  }
  if (Object.keys(rates).length === 0 || !source) {
    logger.warn("fx: no universal rate payload");
    return false;
  }
  rates.USD = 1;

  await getFirestore().doc("fx/latest").set(
    {
      base: "USD",
      rates,
      asOf: asOf ?? FieldValue.serverTimestamp(),
      source,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true }
  );
  logger.info("fx: wrote fx/latest", { source, currencies: Object.keys(rates).length });
  return true;
}

async function fetchYahooFx(currencies: string[]) {
  const symbols = currencies.filter((code) => code !== "USD");
  if (symbols.length === 0) return { rates: { USD: 1 }, asOf: null };
  try {
    const response = await fetch(yahooSparkUrl(symbols), {
      headers: {
        Accept: "application/json",
        "User-Agent": "Mozilla/5.0",
      },
    });
    if (!response.ok) {
      logger.warn("fx: Yahoo HTTP error", { status: response.status });
      return null;
    }
    return parseYahooSpark(await response.json());
  } catch (err) {
    logger.warn("fx: Yahoo failed", { error: err instanceof Error ? err.message : String(err) });
    return null;
  }
}

async function fetchFrankfurter() {
  const feedUrl = (process.env.FX_FEED_URL ?? "").trim() || DEFAULT_FX_FEED_URL;
  try {
    const response = await fetch(feedUrl, { headers: { Accept: "application/json" } });
    if (!response.ok) return null;
    return parseFxFeedPayload(await response.json());
  } catch (err) {
    logger.warn("fx: Frankfurter failed", {
      error: err instanceof Error ? err.message : String(err),
    });
    return null;
  }
}

/**
 * Daily scheduler (07:00 UTC) for FX reference rates.
 * Primary source is Yahoo Finance for any ISO currency. Frankfurter is the fallback.
 * Never invents a rate: a bad payload is skipped.
 */
export const fxRates = onSchedule(
  {
    schedule: "0 7 * * *",
    region: "us-central1",
    timeoutSeconds: 120,
  },
  async (_event) => {
    await writeUniversalFx();
  }
);
