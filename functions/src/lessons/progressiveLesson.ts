import { speakableAmount } from "../shared/advice";

export interface PriorLessonBrief {
  index: number;
  title: string;
  objective?: string;
  takeaway?: string;
}

export interface ProgressiveLearner {
  countryCode: string;
  currency: string;
  goal: string;
  lifeStage: string;
  incomeCents: number;
  completedCount: number;
  weakLesson: string | null;
  topCategory: string | null;
}

/**
 * Prompt for the next lesson in an open-ended path.
 * One call produces one lesson. The path continues the next time the learner
 * finishes that lesson. There is no last lesson.
 */
export function buildProgressiveLessonPrompt(params: {
  locale: "fr" | "en";
  index: number;
  starterIds: readonly string[];
  prior: PriorLessonBrief[];
  learner: ProgressiveLearner;
}): string {
  const langName = params.locale === "en" ? "English" : "French";
  const currencyLabel =
    params.learner.currency === "XAF" || params.learner.currency === "XOF"
      ? "FCFA"
      : params.learner.currency || "the learner's currency";
  const income =
    params.learner.incomeCents > 0
      ? speakableAmount(params.learner.incomeCents, params.learner.currency || "XAF")
      : "not set";
  const earlier = params.prior.length > 6 ? params.prior.length - 6 : 0;
  const recent = params.prior.slice(-6);
  const priorBlock =
    recent.length === 0
      ? "(none yet — this is the first lesson after the starter path)"
      : recent
          .map((lesson) => {
            const extra = [lesson.objective, lesson.takeaway].filter(Boolean).join(" ");
            return `- ${lesson.index}. ${lesson.title}${extra ? ` — ${extra}` : ""}`;
          })
          .join("\n");

  return `You are Sipho, an educational money coach. Produce ONE new micro-lesson as JSON.
ALL user-facing strings must be in ${langName} only. Never mix languages.

This is lesson number ${params.index} on an open-ended path. It continues the lessons already generated. There is no final lesson: the next one will be written only after the learner finishes this one.
${earlier > 0 ? `${earlier} earlier generated lessons exist and must not be repeated.` : ""}

Starter lessons already finished (do not repeat): ${params.starterIds.join(", ")}.

Lessons already generated, oldest context last:
${priorBlock}

Learner (no names, no account ids):
- Country: ${params.learner.countryCode}
- Currency: ${currencyLabel}
- Goal: ${params.learner.goal || "none"}
- Life stage: ${params.learner.lifeStage || "unknown"}
- Monthly income: ${income}
- Lessons completed so far: ${params.learner.completedCount}
- Lesson they struggled with: ${params.learner.weakLesson || "none recorded"}
- Heaviest spending category lately: ${params.learner.topCategory || "none recorded"}

STRICT:
- Build on the previous generated lessons. Teach the next idea, do not restart.
- Educational only. Not personalized financial, tax, or investment advice.
- No bank, broker, or product brand.
- Speak only in ${currencyLabel}. NEVER say "cents", "centimes", or any minor unit. Do not invent amounts.
- At least one info step, one quiz with exactly 3 choices and exactly one correct, one trueFalse.
- 3 to 5 steps. Short strings for a phone screen.

Return JSON only:
{
  "emoji": "📘",
  "title": "...",
  "objective": "...",
  "steps": [
    {"type":"info","emoji":"📦","title":"...","body":"...","points":["..."]},
    {"type":"quiz","question":"...","choices":[{"text":"...","correct":true},{"text":"...","correct":false},{"text":"...","correct":false}],"explanation":"..."},
    {"type":"trueFalse","statement":"...","answer":false,"explanation":"..."}
  ],
  "takeaways": ["...","..."]
}`;
}
