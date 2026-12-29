import { describe, expect, it } from "vitest";
import { formatDay, formatTugrik } from "./format";
import { campaignFunds, rewardLabel } from "./reward";
import { aCampaign, aVoucherCampaign } from "./test/fixtures";

describe("how a reward is written", () => {
  it("names the money, the voucher or both", () => {
    expect(rewardLabel(aCampaign())).toBe(formatTugrik(700));
    expect(rewardLabel(aVoucherCampaign())).toBe("Тасалбар");
    expect(rewardLabel(aVoucherCampaign({ rewardKind: "MONEY_AND_VOUCHER", rewardPerUser: 500 }))).toBe(
      `${formatTugrik(500)} + тасалбар`,
    );
  });

  it("counts a money budget in ₮", () => {
    expect(campaignFunds(aCampaign({ totalBudget: 1_000, remainingBudget: 250 }))).toEqual({
      total: formatTugrik(1_000),
      spent: formatTugrik(750),
      left: formatTugrik(250),
      spentPercent: 75,
    });
  });

  it("counts a voucher-only campaign in vouchers, never as 0 ₮", () => {
    expect(campaignFunds(aVoucherCampaign())).toEqual({
      total: "200 тасалбар",
      spent: "50 тасалбар",
      left: "150 тасалбар",
      spentPercent: 25,
    });
  });

  it("does not divide by an unknown total", () => {
    expect(campaignFunds(aVoucherCampaign({ targetViewers: null })).spentPercent).toBe(0);
  });

  it("prints a calendar day without shifting it", () => {
    expect(formatDay("2027-01-31")).toBe("2027.01.31");
  });
});
