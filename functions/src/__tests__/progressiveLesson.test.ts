import { buildProgressiveLessonPrompt } from "../lessons/progressiveLesson";

describe("progressive lesson prompt", () => {
  const prompt = buildProgressiveLessonPrompt({
    locale: "fr",
    index: 3,
    starterIds: ["emergency_fund"],
    prior: [
      {
        index: 1,
        title: "Le coussin du mois",
        objective: "Nommer une réserve",
        takeaway: "Une réserve a un nom",
      },
      { index: 2, title: "Le petit virement", objective: "Mettre de côté d'abord" },
    ],
    learner: {
      countryCode: "CM",
      currency: "XAF",
      goal: "save_for_project",
      lifeStage: "working",
      incomeCents: 25_000_000,
      completedCount: 14,
      weakLesson: "inflation_101",
      topCategory: "groceries",
    },
  });

  test("continues from the lessons already generated", () => {
    expect(prompt).toContain("Le coussin du mois");
    expect(prompt).toContain("Le petit virement");
    expect(prompt).toContain("lesson number 3");
    expect(prompt).toContain("no final lesson");
    expect(prompt).toContain("inflation_101");
    expect(prompt).toContain("groceries");
  });

  test("speaks FCFA and never asks for centimes", () => {
    expect(prompt).toContain("FCFA");
    expect(prompt).not.toMatch(/\d[\d\s]*centimes/);
    expect(prompt).toContain("250");
  });
});
