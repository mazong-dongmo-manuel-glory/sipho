import { onCall } from "firebase-functions/v2/https";
import { getFirestore } from "firebase-admin/firestore";
import { fetchCountryNews } from "./economyNewsFetch";
import { writeOfficialEconomy } from "./officialIndicators";
import { writeUniversalFx } from "./fxRates";
import { logger } from "../shared/logger";
import {
  SECURE_CALLABLE_OPTIONS,
  enforceRateLimit,
  requireAuthUid,
} from "../shared/security";

/**
 * Fills `fx/latest` and `economyNews/{country}` for the signed-in user.
 * Staging (and any environment) can show rates and headlines without waiting for the daily job.
 */
export const refreshMarketData = onCall(SECURE_CALLABLE_OPTIONS, async (request) => {
  const uid = requireAuthUid(request);
  await enforceRateLimit({
    uid,
    action: "refreshMarketData",
    maxRequests: 6,
    windowMs: 60 * 60 * 1000,
  });

  const user = (await getFirestore().doc(`users/${uid}`).get()).data() ?? {};
  const rawCountry = typeof user.countryCode === "string" ? user.countryCode.trim().toUpperCase() : "";
  const country = /^[A-Z]{2}$/.test(rawCountry) ? rawCountry : "WORLD";
  const currency = typeof user.currency === "string" ? user.currency.trim().toUpperCase() : "";

  const fx = await writeUniversalFx(currency ? [currency] : []);
  const news = await writeNews(country);
  const indicators = await writeOfficialEconomy([country]);

  return { fx, newsCountry: country, currency, newsItems: news, indicators };
});

async function writeNews(country: string): Promise<number> {
  try {
    const gnewsKey = (process.env.GNEWS_API_KEY ?? "").trim();
    const doc = await fetchCountryNews(country, gnewsKey);
    await getFirestore().doc(`economyNews/${country}`).set(doc, { merge: false });
    if (country !== "WORLD") {
      const world = await fetchCountryNews("WORLD", gnewsKey);
      await getFirestore().doc("economyNews/WORLD").set(world, { merge: false });
    }
    return doc.items.length;
  } catch (err) {
    logger.warn("refreshMarketData: news failed", {
      country,
      error: err instanceof Error ? err.message : String(err),
    });
    return 0;
  }
}
