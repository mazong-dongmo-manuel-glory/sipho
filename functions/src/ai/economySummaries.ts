import { onSchedule } from "firebase-functions/v2/scheduler";
import { logger } from "../shared/logger";
import { OFFICIAL_ECONOMY_CODES, refreshOfficialSummaries } from "../economy/officialIndicators";

/**
 * Daily scheduler (06:30 UTC). Restates indicators already stored in `economy/{code}`.
 * Does not call a model and does not fill in a missing number.
 */
export const economySummaries = onSchedule(
  {
    schedule: "30 6 * * *",
    region: "us-central1",
    timeoutSeconds: 120,
  },
  async (_event) => {
    const updated = await refreshOfficialSummaries([...OFFICIAL_ECONOMY_CODES]);
    logger.info("economySummaries done", { updated });
  }
);
