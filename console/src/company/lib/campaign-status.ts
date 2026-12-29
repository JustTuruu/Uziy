import type { BadgeTone } from "@uziy/ui";
import type { CampaignStatus } from "./api";

/**
 * Single source of truth for how a campaign status is labelled and coloured
 * in both the company and the admin panels, and which status changes a
 * company may make itself.
 *
 * Lifecycle: create → PENDING (awaiting admin moderation) → ACTIVE | REJECTED. After that the company can
 * pause / resume / complete; everything else is admin-only.
 */

const CAMPAIGN_STATUS_LABEL: Record<CampaignStatus, string> = {
  PENDING: "Хянагдаж буй",
  ACTIVE: "Идэвхтэй",
  PAUSED: "Түр зогсоосон",
  COMPLETED: "Дууссан",
  REJECTED: "Татгалзсан",
};

const CAMPAIGN_STATUS_TONE: Record<CampaignStatus, BadgeTone> = {
  PENDING: "info",
  ACTIVE: "success",
  PAUSED: "neutral",
  COMPLETED: "neutral",
  REJECTED: "danger",
};

export function campaignStatusLabel(status: CampaignStatus): string {
  return CAMPAIGN_STATUS_LABEL[status] ?? status;
}

export function campaignStatusTone(status: CampaignStatus): BadgeTone {
  return CAMPAIGN_STATUS_TONE[status] ?? "neutral";
}

/** Statuses a company may set on its own campaign via PATCH …/status. */
export type CompanySettableStatus = "ACTIVE" | "PAUSED" | "COMPLETED";

const COMPANY_TRANSITIONS: Partial<
  Record<CampaignStatus, readonly CompanySettableStatus[]>
> = {
  ACTIVE: ["PAUSED", "COMPLETED"],
  PAUSED: ["ACTIVE", "COMPLETED"],
};

/**
 * What the company may switch this campaign to (mirrors the backend rule:
 * ACTIVE→PAUSED, PAUSED→ACTIVE, ACTIVE|PAUSED→COMPLETED; nothing else).
 */
export function companyStatusTransitions(
  from: CampaignStatus,
): readonly CompanySettableStatus[] {
  return COMPANY_TRANSITIONS[from] ?? [];
}

/** Approved at some point, so its budget is really in play (PENDING waits for the admin, REJECTED never ran). */
export function isCampaignApproved(status: CampaignStatus): boolean {
  return status !== "PENDING" && status !== "REJECTED";
}

/** Statuses in which the company may still set its own cover image (mirrors the backend rule). */
const COVER_EDITABLE: ReadonlySet<CampaignStatus> = new Set(["PENDING"]);

/**
 * The cover is part of what the admin approves, so the company may change it
 * only until approval.
 */
export function canEditCover(status: CampaignStatus): boolean {
  return COVER_EDITABLE.has(status);
}

/** What a company reads while its campaign waits: the payment is settled with Uziy, not in the app. */
export const WAITING_FOR_APPROVAL =
  "Төлбөрөө Uziy-тэй тохирсны дагуу шилжүүлнэ. Төлбөр орж, админ шалгаж баталгаажуулсны дараа судалгаа идэвхжинэ.";

/** Asked in a dialog before a campaign is finished for good (a COMPLETED campaign cannot be resumed). */
export const COMPLETE_CONFIRM = {
  title: "Судалгааг дуусгах уу?",
  message: "Дууссан судалгааг дахин идэвхжүүлэх боломжгүй.",
  confirmLabel: "Дуусгах",
} as const;
