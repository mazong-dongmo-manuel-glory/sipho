import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { logger } from "../shared/logger";

/** Country packs Sipho already reads from `economy/{code}`. */
export const OFFICIAL_ECONOMY_CODES = ["CA", "FR", "CM", "CI", "SN", "WORLD"] as const;

export type OfficialIndicatorKey = "inflation" | "unemployment" | "lending_rate" | "policy_rate";

export interface OfficialIndicator {
  key: OfficialIndicatorKey;
  value: number;
  date: string;
  source: string;
  unit: "percent";
  labelFr: string;
  labelEn: string;
}

const LABELS: Record<OfficialIndicatorKey, { fr: string; en: string }> = {
  inflation: { fr: "Inflation", en: "Inflation" },
  unemployment: { fr: "Chômage", en: "Unemployment" },
  lending_rate: { fr: "Taux d'intérêt", en: "Lending rate" },
  policy_rate: { fr: "Taux directeur", en: "Policy rate" },
};

const WORLD_BANK_SERIES: { key: OfficialIndicatorKey; id: string }[] = [
  { key: "inflation", id: "FP.CPI.TOTL.ZG" },
  { key: "unemployment", id: "SL.UEM.TOTL.ZS" },
  { key: "lending_rate", id: "FR.INR.LEND" },
];

const BOC_POLICY_SERIES = "V39079";
const BOC_POLICY_URL = `https://www.bankofcanada.ca/valet/observations/${BOC_POLICY_SERIES}/json?recent=1`;
const ECB_POLICY_URL =
  "https://data-api.ecb.europa.eu/service/data/FM/D.U2.EUR.4F.KR.DFR.LEV?lastNObservations=1&format=csvdata";

/**
 * Most recent non-empty World Bank observation.
 * `1W` / `WLD` is the world aggregate stored as `WORLD`.
 */
export function parseWorldBankPayload(
  raw: unknown,
  key: OfficialIndicatorKey,
  seriesId: string,
  allowed: ReadonlySet<string>
): { code: string; indicator: OfficialIndicator }[] {
  if (!Array.isArray(raw) || raw.length < 2 || !Array.isArray(raw[1])) return [];
  const out: { code: string; indicator: OfficialIndicator }[] = [];
  for (const row of raw[1]) {
    if (!row || typeof row !== "object") continue;
    const record = row as Record<string, unknown>;
    const country = record.country as { id?: unknown } | undefined;
    const countryId = typeof country?.id === "string" ? country.id.toUpperCase() : "";
    const iso3 = typeof record.countryiso3code === "string" ? record.countryiso3code.toUpperCase() : "";
    const code = countryId === "1W" || iso3 === "WLD" ? "WORLD" : countryId;
    if (!allowed.has(code)) continue;
    const date = typeof record.date === "string" ? record.date.trim() : "";
    const decimals = typeof record.decimal === "number" ? record.decimal : 1;
    const value = roundPercent(record.value, decimals);
    if (value === null || !date) continue;
    out.push({ code, indicator: indicator(key, value, date, `World Bank ${seriesId}`) });
  }
  return out;
}

/** True when the universal feed has no interest figure, so a local central-bank feed may fill the gap. */
export function needsLocalPolicyFallback(items: OfficialIndicator[]): boolean {
  return !items.some((item) => item.key === "lending_rate" || item.key === "policy_rate");
}

/** Bank of Canada target for the overnight rate. Optional fallback for Canada only. */
export function parseBankOfCanadaPolicy(raw: unknown): OfficialIndicator | null {
  if (!raw || typeof raw !== "object") return null;
  const observations = (raw as { observations?: unknown }).observations;
  if (!Array.isArray(observations) || observations.length === 0) return null;
  const latest: unknown = observations[0];
  if (!latest || typeof latest !== "object") return null;
  const row = latest as Record<string, unknown>;
  const date = typeof row.d === "string" ? row.d.trim() : "";
  const point = row[BOC_POLICY_SERIES];
  if (!point || typeof point !== "object") return null;
  const value = roundPercent((point as { v?: unknown }).v, 2);
  if (value === null || !date) return null;
  return indicator("policy_rate", value, date, `Bank of Canada ${BOC_POLICY_SERIES}`);
}

/** ECB deposit facility rate. France uses the euro-area policy rate. */
export function parseEcbPolicyCsv(csv: string): OfficialIndicator | null {
  const lines = csv
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter((line) => line.length > 0);
  if (lines.length < 2) return null;
  const header = splitCsv(lines[0]);
  const dateIdx = header.indexOf("TIME_PERIOD");
  const valueIdx = header.indexOf("OBS_VALUE");
  if (dateIdx < 0 || valueIdx < 0) return null;
  const row = splitCsv(lines[1]);
  const date = (row[dateIdx] ?? "").trim();
  const value = roundPercent(row[valueIdx], 2);
  if (value === null || !date) return null;
  return indicator("policy_rate", value, date, "ECB deposit facility rate");
}

export function summaryFor(indicators: OfficialIndicator[]): { fr: string; en: string } | null {
  if (indicators.length === 0) return null;
  const fr = indicators
    .map((item) => `${item.labelFr} ${formatPercent(item.value, true)} (${item.source}, ${item.date}).`)
    .join(" ");
  const en = indicators
    .map((item) => `${item.labelEn} ${formatPercent(item.value, false)} (${item.source}, ${item.date}).`)
    .join(" ");
  return {
    fr: `Chiffres officiels datés. ${fr}`,
    en: `Dated official figures. ${en}`,
  };
}

export function cardsFor(indicators: OfficialIndicator[]): Record<string, unknown>[] {
  return indicators.map((item) => ({
    id: item.key,
    titleFr: item.labelFr,
    titleEn: item.labelEn,
    valueFr: formatPercent(item.value, true),
    valueEn: formatPercent(item.value, false),
    source: item.source,
    asOf: item.date,
  }));
}

export function indicatorsMap(
  indicators: OfficialIndicator[]
): Record<string, { value: number; date: string; source: string; unit: "percent" }> {
  const map: Record<string, { value: number; date: string; source: string; unit: "percent" }> = {};
  for (const item of indicators) {
    map[item.key] = {
      value: item.value,
      date: item.date,
      source: item.source,
      unit: item.unit,
    };
  }
  return map;
}

/**
 * Fetches dated official series and writes `economy/{code}` only for countries
 * that returned at least one real observation. Missing series are omitted.
 */
export async function writeOfficialEconomy(codes: string[]): Promise<string[]> {
  const allowed = new Set(codes.map((code) => code.trim().toUpperCase()).filter(Boolean));
  if (allowed.size === 0) return [];

  const byCountry = new Map<string, OfficialIndicator[]>();
  const ensure = (code: string) => {
    const list = byCountry.get(code) ?? [];
    byCountry.set(code, list);
    return list;
  };

  await Promise.all(
    WORLD_BANK_SERIES.map(async (series) => {
      const wbCodes = [...allowed].map((code) => (code === "WORLD" ? "WLD" : code)).join(";");
      const url =
        `https://api.worldbank.org/v2/country/${wbCodes}/indicator/${series.id}` +
        "?format=json&mrnev=1&per_page=60";
      const payload = await fetchJson(url);
      if (!payload) return;
      for (const row of parseWorldBankPayload(payload, series.key, series.id, allowed)) {
        ensure(row.code).push(row.indicator);
      }
    })
  );

  if (allowed.has("CA") && needsLocalPolicyFallback(byCountry.get("CA") ?? [])) {
    const policy = parseBankOfCanadaPolicy(await fetchJson(BOC_POLICY_URL));
    if (policy) ensure("CA").push(policy);
  }
  if (allowed.has("FR") && needsLocalPolicyFallback(byCountry.get("FR") ?? [])) {
    const csv = await fetchText(ECB_POLICY_URL);
    const policy = csv ? parseEcbPolicyCsv(csv) : null;
    if (policy) ensure("FR").push(policy);
  }

  const written: string[] = [];
  const db = getFirestore();
  const order: OfficialIndicator["key"][] = [
    "inflation",
    "unemployment",
    "lending_rate",
    "policy_rate",
  ];
  for (const [code, items] of byCountry) {
    if (!allowed.has(code) || items.length === 0) continue;
    const ordered = order
      .map((key) => items.find((item) => item.key === key))
      .filter((item): item is OfficialIndicator => item !== undefined);
    const summary = summaryFor(ordered);
    if (!summary) continue;
    await db.doc(`economy/${code}`).set(
      {
        countryCode: code,
        indicators: indicatorsMap(ordered),
        dailyCards: cardsFor(ordered),
        summary,
        source: [...new Set(ordered.map((item) => item.source))].join(", "),
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
    written.push(code);
  }
  logger.info("official indicators written", { written });
  return written;
}

/** Rewrites bilingual summaries from indicators already stored. Never fills a gap. */
export async function refreshOfficialSummaries(codes: string[]): Promise<string[]> {
  const db = getFirestore();
  const updated: string[] = [];
  for (const code of codes) {
    const ref = db.doc(`economy/${code}`);
    const snap = await ref.get();
    const data = snap.data();
    const raw: unknown = data?.indicators;
    if (!raw || typeof raw !== "object") continue;
    const items: OfficialIndicator[] = [];
    for (const [key, value] of Object.entries(raw as Record<string, unknown>)) {
      if (!isIndicatorKey(key) || !value || typeof value !== "object") continue;
      const row = value as { value?: unknown; date?: unknown; source?: unknown };
      if (typeof row.value !== "number" || !Number.isFinite(row.value)) continue;
      if (typeof row.date !== "string" || !row.date.trim()) continue;
      if (typeof row.source !== "string" || !row.source.trim()) continue;
      items.push(indicator(key, row.value, row.date.trim(), row.source.trim()));
    }
    const summary = summaryFor(items);
    if (!summary) continue;
    await ref.set({ summary, dailyCards: cardsFor(items) }, { merge: true });
    updated.push(code);
  }
  return updated;
}

function isIndicatorKey(key: string): key is OfficialIndicatorKey {
  return (
    key === "inflation" ||
    key === "unemployment" ||
    key === "lending_rate" ||
    key === "policy_rate"
  );
}

function indicator(
  key: OfficialIndicatorKey,
  value: number,
  date: string,
  source: string
): OfficialIndicator {
  return {
    key,
    value,
    date,
    source,
    unit: "percent",
    labelFr: LABELS[key].fr,
    labelEn: LABELS[key].en,
  };
}

function roundPercent(raw: unknown, digits: number): number | null {
  if (typeof raw === "string" && raw.trim() === "") return null;
  const value = typeof raw === "number" ? raw : typeof raw === "string" ? Number(raw) : NaN;
  if (!Number.isFinite(value)) return null;
  const places = Math.min(2, Math.max(0, digits));
  const factor = 10 ** places;
  return Math.round(value * factor) / factor;
}

function formatPercent(value: number, fr: boolean): string {
  const text = Number.isInteger(value) ? value.toFixed(0) : String(value);
  return `${fr ? text.replace(".", ",") : text} %`;
}

function splitCsv(line: string): string[] {
  const cells: string[] = [];
  let current = "";
  let quoted = false;
  for (let i = 0; i < line.length; i += 1) {
    const char = line[i];
    if (char === '"') {
      if (quoted && line[i + 1] === '"') {
        current += '"';
        i += 1;
      } else {
        quoted = !quoted;
      }
      continue;
    }
    if (char === "," && !quoted) {
      cells.push(current);
      current = "";
      continue;
    }
    current += char;
  }
  cells.push(current);
  return cells;
}

async function fetchJson(url: string): Promise<unknown> {
  try {
    const response = await fetch(url, { headers: { Accept: "application/json" } });
    if (!response.ok) {
      logger.warn("official indicator HTTP error", { url, status: response.status });
      return null;
    }
    return await response.json();
  } catch (err) {
    logger.warn("official indicator fetch failed", {
      url,
      error: err instanceof Error ? err.message : String(err),
    });
    return null;
  }
}

async function fetchText(url: string): Promise<string | null> {
  try {
    const response = await fetch(url, { headers: { Accept: "text/csv" } });
    if (!response.ok) {
      logger.warn("official indicator HTTP error", { url, status: response.status });
      return null;
    }
    return await response.text();
  } catch (err) {
    logger.warn("official indicator fetch failed", {
      url,
      error: err instanceof Error ? err.message : String(err),
    });
    return null;
  }
}
