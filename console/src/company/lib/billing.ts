import type { Campaign } from "./api";
import { isCampaignApproved } from "./campaign-status";

/**
 * Billing helpers for the company panel. There is no account balance /
 * top-up concept and nothing is paid in the app: the company settles each
 * campaign's total with Uziy outside it, and the admin then approves.
 */

export interface CampaignInvoice {
  /** What the company owes — the campaign's (server-computed) budget. */
  payable: number;
  targetViewers: number;
  rewardPerViewer: number;
  /** Paid out to viewers in total. The platform's cut is never shown to the company (owner, 2026-10-30). */
  rewardsTotal: number;
}

/**
 * Invoice breakdown for one campaign, built only from server-returned
 * values (the server priced it; the client never re-derives the price).
 */
export function campaignInvoice(c: Campaign): CampaignInvoice {
  const targetViewers =
    c.targetViewers ??
    (c.costPerView > 0 ? Math.floor(c.totalBudget / c.costPerView) : 0);
  const payable = c.totalBudget;
  const rewardsTotal = c.rewardPerUser * targetViewers;
  return {
    payable,
    targetViewers,
    rewardPerViewer: c.rewardPerUser,
    rewardsTotal,
  };
}

export interface CampaignBudgetSummary {
  activeCount: number;
  /** Spent so far on approved campaigns. */
  totalSpent: number;
  /** Not yet spent on approved campaigns (waiting and rejected ones are excluded). */
  totalRemaining: number;
}

export function summarizeCampaignBudgets(
  campaigns: Campaign[],
): CampaignBudgetSummary {
  const summary: CampaignBudgetSummary = {
    activeCount: 0,
    totalSpent: 0,
    totalRemaining: 0,
  };
  for (const c of campaigns) {
    if (c.status === "ACTIVE") summary.activeCount += 1;
    if (!isCampaignApproved(c.status)) continue;
    summary.totalSpent += c.totalBudget - c.remainingBudget;
    summary.totalRemaining += c.remainingBudget;
  }
  return summary;
}
