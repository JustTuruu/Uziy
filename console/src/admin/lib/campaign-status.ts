import type { BadgeTone } from "@uziy/ui";
import type { CampaignStatus } from "./api";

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

/** Approved at some point, so its budget is really in play (PENDING waits for the admin, REJECTED never ran). */
export function isCampaignApproved(status: CampaignStatus): boolean {
  return status !== "PENDING" && status !== "REJECTED";
}
