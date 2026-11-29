import { interpretReceiptModelJson } from "../ai/parseReceipt";

describe("interpretReceiptModelJson", () => {
  test("keeps a complete reading", () => {
    expect(
      interpretReceiptModelJson({
        isReceipt: true,
        amountCents: 1845,
        currency: "cad",
        category: "groceries",
        merchant: "IGA",
        date: "2026-11-29",
        confidence: 0.91,
      })
    ).toEqual({
      isReceipt: true,
      amountCents: 1845,
      currency: "CAD",
      category: "groceries",
      merchant: "IGA",
      date: "2026-11-29",
      confidence: 0.91,
    });
  });

  test("accepts a decimal total, a day-first date, and a french category", () => {
    const reading = interpretReceiptModelJson({
      isReceipt: true,
      amountCents: "18,45",
      currency: "CAD",
      category: "épicerie",
      merchant: "Boulangerie",
      date: "29/11/2026",
      confidence: 0.4,
    });
    expect(reading.amountCents).toBe(1845);
    expect(reading.date).toBe("2026-11-29");
    expect(reading.category).toBe("groceries");
    expect(reading.isReceipt).toBe(true);
  });

  test("returns an empty reading instead of rejecting a partial model payload", () => {
    expect(interpretReceiptModelJson({ isReceipt: false, merchant: "" })).toEqual({
      isReceipt: false,
      amountCents: null,
      currency: null,
      category: null,
      merchant: null,
      date: null,
      confidence: 0,
    });
  });
});
