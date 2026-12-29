import { describe, expect, it } from "vitest";
import { formatDate, formatDay } from "./format";

describe("days are printed year first", () => {
  it("prints a moment as its local day, whatever the browser's locales", () => {
    expect(formatDate(new Date(2026, 11, 26, 23, 59))).toBe("2026.12.26");
    expect(formatDate(new Date(2027, 0, 5).toISOString())).toBe("2027.01.05");
  });

  it("prints a calendar day without shifting it", () => {
    expect(formatDay("2027-01-31")).toBe("2027.01.31");
  });
});
