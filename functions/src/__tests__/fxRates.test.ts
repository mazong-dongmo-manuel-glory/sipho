import { parseFxFeedPayload, parseYahooSpark, yahooSparkUrl } from "../economy/fxRates";

describe("parseFxFeedPayload", () => {
  test("accepts frankfurter-style payloads", () => {
    const parsed = parseFxFeedPayload({
      base: "usd",
      date: "2026-11-17",
      rates: { cad: 1.39, eur: 0.92, xof: 600 },
    });
    expect(parsed).toEqual({
      base: "USD",
      rates: { CAD: 1.39, EUR: 0.92, XOF: 600 },
      asOf: new Date("2026-11-17"),
    });
  });

  test("rejects empty or invalid rates", () => {
    expect(parseFxFeedPayload(null)).toBeNull();
    expect(parseFxFeedPayload({ base: "USD", rates: {} })).toBeNull();
    expect(parseFxFeedPayload({ base: "USD", rates: { CAD: 0 } })).toBeNull();
    expect(parseFxFeedPayload({ rates: { CAD: 1.3 } })).toBeNull();
  });

  test("reads Yahoo spark quotes for any currency, including XAF", () => {
    const url = decodeURIComponent(yahooSparkUrl(["XAF", "usd", "NGN"]));
    expect(url).toContain("USDXAF=X");
    expect(url).toContain("USDNGN=X");
    expect(url).not.toContain("USDUSD");

    const parsed = parseYahooSpark({
      spark: {
        result: [
          {
            symbol: "USDXAF=X",
            response: [
              {
                meta: {
                  currency: "XAF",
                  regularMarketPrice: 597.65,
                  regularMarketTime: 1795548704,
                },
              },
            ],
          },
          {
            symbol: "USDNGN=X",
            response: [{ meta: { currency: "NGN", regularMarketPrice: 0 } }],
          },
        ],
      },
    });
    expect(parsed?.rates.XAF).toBe(597.65);
    expect(parsed?.rates.USD).toBe(1);
    expect(parsed?.rates.NGN).toBeUndefined();
    expect(parsed?.asOf?.toISOString()).toBe("2026-11-24T19:31:44.000Z");
  });
});
