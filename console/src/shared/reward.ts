import type { Schema } from "@uziy/api-types";
import { formatNumber, formatTugrik } from "./format";

/**
 * How a campaign's reward and budget are written everywhere (owner, 2026-12-26). A campaign may reward with money, a
 * voucher or both; a voucher-only one moves no money, so its "budget" is its vouchers and a "0 ₮" would mislead.
 */

type Campaign = Schema<"CampaignDto">;
export type RewardKind = Campaign["rewardKind"];

export function paysMoney(kind: RewardKind): boolean {
  return kind !== "VOUCHER";
}

const vouchers = (n: number) => `${formatNumber(n)} тасалбар`;

/** What one viewer gets: "700 ₮", "700 ₮ + тасалбар" or "Тасалбар". */
export function rewardLabel(c: Campaign): string {
  if (!paysMoney(c.rewardKind)) return "Тасалбар";
  return c.voucher ? `${formatTugrik(c.rewardPerUser)} + тасалбар` : formatTugrik(c.rewardPerUser);
}

export interface CampaignFunds {
  total: string;
  spent: string;
  left: string;
  /** 0–100, for progress bars. */
  spentPercent: number;
}

/** The campaign's budget, in ₮ or — when it carries no money — in vouchers. */
export function campaignFunds(c: Campaign): CampaignFunds {
  const [total, left, print] = paysMoney(c.rewardKind)
    ? [c.totalBudget, c.remainingBudget, formatTugrik]
    : [c.targetViewers ?? 0, c.voucher?.left ?? 0, vouchers];
  return {
    total: print(total),
    spent: print(total - left),
    left: print(left),
    spentPercent: total > 0 ? Math.round(((total - left) / total) * 100) : 0,
  };
}
