import { HttpsError, onCall } from "firebase-functions/v2/https";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { z } from "zod";
import { callGeminiJson } from "../ai/geminiClient";
import { logger } from "../shared/logger";
import { buildProgressiveLessonPrompt, PriorLessonBrief } from "./progressiveLesson";
import {
  ALL_LESSON_IDS,
  generatedLessonIdFor,
  generatedLessonIndex,
  isGeneratedLessonId,
} from "../shared/lessonPath";
import {
  SECURE_CALLABLE_OPTIONS,
  enforceRateLimit,
  parseInput,
  requireAuthUid,
} from "../shared/security";

const db = () => getFirestore();

const InputSchema = z.object({
  locale: z.enum(["fr", "en"]).optional(),
  /** How many new lessons to append. Lesson completion asks for 3. */
  count: z.number().int().min(1).max(3).optional(),
});

const AiLessonSchema = z.object({
  title: z.string().trim().min(3).max(160),
  objective: z.string().trim().min(3).max(280),
  emoji: z.string().trim().min(1).max(8),
  steps: z
    .array(
      z.discriminatedUnion("type", [
        z.object({
          type: z.literal("info"),
          emoji: z.string().trim().min(1).max(8),
          title: z.string().trim().min(1).max(120),
          body: z.string().trim().min(1).max(600),
          points: z.array(z.string().trim().min(1).max(160)).max(3).optional().default([]),
        }),
        z.object({
          type: z.literal("quiz"),
          question: z.string().trim().min(1).max(280),
          choices: z
            .array(
              z.object({
                text: z.string().trim().min(1).max(160),
                correct: z.boolean(),
              })
            )
            .length(3),
          explanation: z.string().trim().min(1).max(400),
        }),
        z.object({
          type: z.literal("trueFalse"),
          statement: z.string().trim().min(1).max(280),
          answer: z.boolean(),
          explanation: z.string().trim().min(1).max(400),
        }),
      ])
    )
    .min(3)
    .max(6),
  takeaways: z.array(z.string().trim().min(1).max(200)).min(2).max(4),
});

type AiLessonPayload = z.infer<typeof AiLessonSchema>;

/**
 * Appends new lessons to `users/{uid}/aiLessons/gen_00N`.
 * `count` 1 reuses an unfinished lesson. `count` 3 (after a completion)
 * always writes three new lessons, each one continuing the last.
 */
export const generateNextLesson = onCall(
  { ...SECURE_CALLABLE_OPTIONS, timeoutSeconds: 180 },
  async (request) => {
  const uid = requireAuthUid(request);
  const { locale: localeOverride, count: requestedCount } = parseInput(
    InputSchema,
    request.data ?? {}
  );
  const count = requestedCount ?? 1;

  await enforceRateLimit({
    uid,
    action: "generateNextLesson",
    maxRequests: 24,
    windowMs: 60 * 60 * 1000,
  });

  const userSnap = await db().doc(`users/${uid}`).get();
  const user = userSnap.data() ?? {};
  if (user.onboardingDone !== true) {
    throw new HttpsError("failed-precondition", "Finish onboarding first.");
  }

  const completed = await completedLessonIds(uid, user.completedLessonIds);
  const existing = await listGeneratedLessons(uid);
  if (count === 1) {
    const open = existing.find((lesson) => !completed.has(lesson.id));
    if (open) {
      return {
        generated: false,
        reused: true,
        count: 0,
        lessonId: open.id,
        locale: open.locale,
      };
    }
  }

  const nextIndex = (existing.at(-1)?.index ?? 0) + 1;
  const lessonId = generatedLessonIdFor(nextIndex);

  const apiKey = process.env.GEMINI_API_KEY ?? "";
  if (!apiKey) {
    logger.warn("generateNextLesson: GEMINI_API_KEY missing", { uid });
    return { generated: false, reason: "no_api_key", lessonId };
  }

  const profileLocale: "fr" | "en" = user.locale === "en" ? "en" : "fr";
  const locale: "fr" | "en" = localeOverride ?? profileLocale;
  const countryCode =
    typeof user.countryCode === "string" && user.countryCode.trim()
      ? user.countryCode.trim().toUpperCase()
      : "ZZ";
  const learner = await learnerContext(uid, user, completed);
  const prior: PriorLessonBrief[] = existing.map((lesson) => ({
    index: lesson.index,
    title: lesson.title,
    objective: lesson.objective,
    takeaway: lesson.takeaway,
  }));

  const written: Array<{ lessonId: string; lesson: Record<string, unknown> }> = [];
  let index = nextIndex;
  for (let n = 0; n < count; n++) {
    const id = generatedLessonIdFor(index);
    const payload = await generateOne({
      apiKey,
      uid,
      locale,
      index,
      prior,
      learner,
    });
    if (!payload) {
      if (written.length === 0) {
        return { generated: false, reason: "generation_failed", lessonId: id, count: 0 };
      }
      break;
    }
    await db().doc(`users/${uid}/aiLessons/${id}`).set({
      lessonId: id,
      slotId: id,
      kind: "generated",
      index,
      countryCode,
      locale,
      personalized: true,
      monolingual: true,
      ...payload,
      generatedAt: FieldValue.serverTimestamp(),
    });
    prior.push({
      index,
      title: payload.title,
      objective: payload.objective,
      takeaway: payload.takeaways[0],
    });
    written.push({
      lessonId: id,
      lesson: { lessonId: id, slotId: id, locale, ...payload },
    });
    index += 1;
  }

  const last = written[written.length - 1];
  await db().doc(`users/${uid}/aiLessonsMeta/state`).set(
    {
      lastGeneratedId: last.lessonId,
      generatedCount: index - 1,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  logger.info("generateNextLesson: wrote", {
    uid,
    count: written.length,
    lessonId: last.lessonId,
    locale,
  });
  return {
    generated: true,
    reused: false,
    count: written.length,
    lessonId: written[0].lessonId,
    lessonIds: written.map((item) => item.lessonId),
    locale,
    lesson: written[0].lesson,
    lessons: written.map((item) => item.lesson),
  };
});

async function completedLessonIds(uid: string, legacy: unknown): Promise<Set<string>> {
  const done = new Set<string>();
  if (Array.isArray(legacy)) {
    for (const id of legacy) {
      if (typeof id === "string") done.add(id);
    }
  }
  const progress = await db().collection(`users/${uid}/lessonProgress`).get();
  for (const doc of progress.docs) done.add(doc.id);
  return done;
}

async function listGeneratedLessons(uid: string): Promise<
  Array<{
    id: string;
    index: number;
    locale: string;
    title: string;
    objective?: string;
    takeaway?: string;
  }>
> {
  const snap = await db().collection(`users/${uid}/aiLessons`).get();
  const lessons = snap.docs
    .filter((doc) => isGeneratedLessonId(doc.id))
    .map((doc) => {
      const data = doc.data();
      const takeaways = Array.isArray(data.takeaways) ? data.takeaways : [];
      const takeaway = takeaways.find((item) => typeof item === "string");
      return {
        id: doc.id,
        index: generatedLessonIndex(doc.id) ?? 0,
        locale: data.locale === "en" ? "en" : "fr",
        title: typeof data.title === "string" ? data.title : "",
        objective: typeof data.objective === "string" ? data.objective : undefined,
        takeaway,
      };
    });
  lessons.sort((a, b) => a.index - b.index);
  return lessons;
}

async function learnerContext(
  uid: string,
  user: FirebaseFirestore.DocumentData,
  completed: Set<string>
) {
  const currency = typeof user.currency === "string" ? user.currency : "";
  const countryCode =
    typeof user.countryCode === "string" && user.countryCode.trim()
      ? user.countryCode.trim().toUpperCase()
      : "ZZ";
  let weakLesson: string | null = null;
  let weakest = 101;
  const progress = await db().collection(`users/${uid}/lessonProgress`).limit(40).get();
  for (const doc of progress.docs) {
    const data = doc.data() as Record<string, unknown>;
    const score = data.lastScore ?? data.score;
    if (typeof score === "number" && score < 70 && score < weakest) {
      weakest = score;
      weakLesson = doc.id;
    }
  }
  let topCategory: string | null = null;
  try {
    const tx = await db()
      .collection(`users/${uid}/transactions`)
      .orderBy("date", "desc")
      .limit(40)
      .get();
    const totals = new Map<string, number>();
    for (const doc of tx.docs) {
      const data = doc.data();
      const category = typeof data.category === "string" ? data.category : "";
      const cents =
        typeof data.amountMainCents === "number"
          ? data.amountMainCents
          : typeof data.amountCents === "number"
            ? data.amountCents
            : 0;
      if (!category || cents <= 0) continue;
      totals.set(category, (totals.get(category) ?? 0) + cents);
    }
    let best = 0;
    for (const [category, cents] of totals) {
      if (cents > best) {
        best = cents;
        topCategory = category;
      }
    }
  } catch (err) {
    logger.warn("generateNextLesson: spending snapshot skipped", {
      uid,
      error: err instanceof Error ? err.message : String(err),
    });
  }
  return {
    countryCode,
    currency,
    goal: typeof user.goal === "string" ? user.goal : "",
    lifeStage: typeof user.lifeStage === "string" ? user.lifeStage : "",
    incomeCents:
      typeof user.monthlyIncomeCents === "number" ? Math.max(0, Math.trunc(user.monthlyIncomeCents)) : 0,
    completedCount: completed.size,
    weakLesson,
    topCategory,
  };
}

async function generateOne(params: {
  apiKey: string;
  uid: string;
  locale: "fr" | "en";
  index: number;
  prior: PriorLessonBrief[];
  learner: Awaited<ReturnType<typeof learnerContext>>;
}): Promise<AiLessonPayload | null> {
  const prompt = buildProgressiveLessonPrompt({
    locale: params.locale,
    index: params.index,
    starterIds: ALL_LESSON_IDS,
    prior: params.prior,
    learner: params.learner,
  });

  const text = await callGeminiJson({
    apiKey: params.apiKey,
    parts: [{ text: prompt }],
    maxOutputTokens: 4096,
    contextLabel: "generateNextLesson",
    uid: params.uid,
  });
  if (!text) return null;
  try {
    const start = text.indexOf("{");
    const end = text.lastIndexOf("}");
    if (start < 0 || end <= start) return null;
    const parsed = AiLessonSchema.safeParse(JSON.parse(text.slice(start, end + 1)));
    if (!parsed.success) {
      logger.warn("generateNextLesson: schema fail", {
        uid: params.uid,
        issues: parsed.error.issues.slice(0, 3),
      });
      return null;
    }
    const quizOk = parsed.data.steps.every((step) => {
      if (step.type !== "quiz") return true;
      return step.choices.filter((choice) => choice.correct).length === 1;
    });
    const hasQuestion = parsed.data.steps.some(
      (step) => step.type === "quiz" || step.type === "trueFalse"
    );
    if (!quizOk || !hasQuestion) return null;
    return parsed.data;
  } catch (err) {
    logger.warn("generateNextLesson: parse error", { uid: params.uid, error: String(err) });
    return null;
  }
}
