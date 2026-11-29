import { onSchedule } from "firebase-functions/v2/scheduler";
import { getFirestore } from "firebase-admin/firestore";
import { logger } from "../shared/logger";
import { fetchCountryNews } from "./economyNewsFetch";
import { OFFICIAL_ECONOMY_CODES, writeOfficialEconomy } from "./officialIndicators";
import { writeUniversalFx } from "./fxRates";

/**
 * Daily scheduler (06:00 UTC).
 * Indicators come from the World Bank for any country code.
 * Rates come from Yahoo Finance, news from Google News.
 * A local central-bank feed is used only when the universal interest series is missing.
 */
export const economyFetch = onSchedule(
  {
    schedule: "0 6 * * *",
    region: "us-central1",
    timeoutSeconds: 180,
  },
  async (_event) => {
    const written = await writeOfficialEconomy([...OFFICIAL_ECONOMY_CODES]);
    const fx = await writeUniversalFx();
    const gnewsKey = (process.env.GNEWS_API_KEY ?? "").trim();
    let news = 0;
    for (const code of OFFICIAL_ECONOMY_CODES) {
      try {
        const doc = await fetchCountryNews(code, gnewsKey);
        await getFirestore().doc(`economyNews/${code}`).set(doc, { merge: false });
        news += doc.items.length;
      } catch (err) {
        logger.warn("economyFetch: news failed", {
          country: code,
          error: err instanceof Error ? err.message : String(err),
        });
      }
    }
    logger.info("economyFetch done", { written, fx, news });
  }
);
