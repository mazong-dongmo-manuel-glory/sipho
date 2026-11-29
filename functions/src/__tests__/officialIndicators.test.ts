import {
  needsLocalPolicyFallback,
  parseBankOfCanadaPolicy,
  parseEcbPolicyCsv,
  parseWorldBankPayload,
  summaryFor,
} from "../economy/officialIndicators";

const allowed = new Set(["CA", "CM", "WORLD"]);

describe("official indicators", () => {
  test("keeps dated World Bank observations and drops empty ones", () => {
    const parsed = parseWorldBankPayload(
      [
        { total: 3 },
        [
          {
            country: { id: "CM" },
            countryiso3code: "CMR",
            date: "2025",
            value: 3.4037,
            decimal: 1,
          },
          {
            country: { id: "1W" },
            countryiso3code: "WLD",
            date: "2025",
            value: 3.0414,
            decimal: 1,
          },
          {
            country: { id: "CA" },
            countryiso3code: "CAN",
            date: "2025",
            value: null,
            decimal: 1,
          },
          {
            country: { id: "FR" },
            countryiso3code: "FRA",
            date: "2025",
            value: 0.9,
            decimal: 1,
          },
        ],
      ],
      "inflation",
      "FP.CPI.TOTL.ZG",
      allowed
    );

    expect(parsed.map((row) => [row.code, row.indicator.value, row.indicator.date])).toEqual([
      ["CM", 3.4, "2025"],
      ["WORLD", 3, "2025"],
    ]);
    expect(parsed.every((row) => row.indicator.source === "World Bank FP.CPI.TOTL.ZG")).toBe(true);
  });

  test("reads the Bank of Canada policy rate", () => {
    const rate = parseBankOfCanadaPolicy({
      observations: [{ d: "2026-11-23", V39079: { v: "2.50" } }],
    });
    expect(rate).toMatchObject({
      key: "policy_rate",
      value: 2.5,
      date: "2026-11-23",
      source: "Bank of Canada V39079",
    });
    expect(parseBankOfCanadaPolicy({ observations: [{ d: "2026-11-23", V39079: { v: "" } }] })).toBeNull();
  });

  test("reads the ECB deposit facility rate", () => {
    const csv = [
      "KEY,TIME_PERIOD,OBS_VALUE,TITLE",
      'FM.D.U2,2026-11-24,2.5,"Deposit facility, level"',
    ].join("\n");
    expect(parseEcbPolicyCsv(csv)).toMatchObject({
      key: "policy_rate",
      value: 2.5,
      date: "2026-11-24",
      source: "ECB deposit facility rate",
    });
    expect(parseEcbPolicyCsv("KEY,TIME_PERIOD\nFM,2026-11-24")).toBeNull();
  });

  test("local policy feeds stay unused when a universal interest figure exists", () => {
    expect(
      needsLocalPolicyFallback([
        {
          key: "inflation",
          value: 3.4,
          date: "2025",
          source: "World Bank FP.CPI.TOTL.ZG",
          unit: "percent",
          labelFr: "Inflation",
          labelEn: "Inflation",
        },
      ])
    ).toBe(true);
    expect(
      needsLocalPolicyFallback([
        {
          key: "lending_rate",
          value: 6.2,
          date: "2024",
          source: "World Bank FR.INR.LEND",
          unit: "percent",
          labelFr: "Taux d'intérêt",
          labelEn: "Lending rate",
        },
      ])
    ).toBe(false);
  });

  test("summary restates only the stored figures", () => {
    const summary = summaryFor([
      {
        key: "inflation",
        value: 3.4,
        date: "2025",
        source: "World Bank FP.CPI.TOTL.ZG",
        unit: "percent",
        labelFr: "Inflation",
        labelEn: "Inflation",
      },
    ]);
    expect(summary?.fr).toContain("3,4 %");
    expect(summary?.fr).toContain("2025");
    expect(summary?.en).toContain("3.4 %");
    expect(summary?.fr).not.toContain("taux directeur");
    expect(summaryFor([])).toBeNull();
  });
});
