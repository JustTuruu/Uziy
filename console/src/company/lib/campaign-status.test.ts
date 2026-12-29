import { describe, expect, it } from "vitest";
import type { CampaignStatus } from "./api";
import {
  canEditCover,
  campaignStatusLabel,
  campaignStatusTone,
  isCampaignApproved,
} from "./campaign-status";

const ALL: CampaignStatus[] = [
  "PENDING",
  "ACTIVE",
  "PAUSED",
  "COMPLETED",
  "REJECTED",
];

describe("campaign status labels", () => {
  it("labels every status in Mongolian", () => {
    expect(campaignStatusLabel("PENDING")).toBe("Хянагдаж буй");
    expect(campaignStatusLabel("ACTIVE")).toBe("Идэвхтэй");
    expect(campaignStatusLabel("PAUSED")).toBe("Түр зогсоосон");
    expect(campaignStatusLabel("COMPLETED")).toBe("Дууссан");
    expect(campaignStatusLabel("REJECTED")).toBe("Татгалзсан");
  });

  it("gives every status its own label", () => {
    const labels = ALL.map((s) => campaignStatusLabel(s));
    expect(new Set(labels).size).toBe(ALL.length);
  });

  it("maps tones: review = info, live = success, rejected = danger", () => {
    expect(campaignStatusTone("PENDING")).toBe("info");
    expect(campaignStatusTone("ACTIVE")).toBe("success");
    expect(campaignStatusTone("PAUSED")).toBe("neutral");
    expect(campaignStatusTone("COMPLETED")).toBe("neutral");
    expect(campaignStatusTone("REJECTED")).toBe("danger");
  });

  it("falls back gracefully for an unknown status from a newer backend", () => {
    const unknown = "ARCHIVED" as CampaignStatus;
    expect(campaignStatusLabel(unknown)).toBe("ARCHIVED");
    expect(campaignStatusTone(unknown)).toBe("neutral");
  });
});

describe("isCampaignApproved", () => {
  it("is false while the campaign waits for the admin and once it is rejected", () => {
    expect(isCampaignApproved("PENDING")).toBe(false);
    expect(isCampaignApproved("REJECTED")).toBe(false);
    for (const s of ["ACTIVE", "PAUSED", "COMPLETED"] as const) {
      expect(isCampaignApproved(s)).toBe(true);
    }
  });
});

describe("canEditCover", () => {
  it("allows the cover before approval only", () => {
    expect(canEditCover("PENDING")).toBe(true);
    for (const s of ["ACTIVE", "PAUSED", "COMPLETED", "REJECTED"] as const) {
      expect(canEditCover(s)).toBe(false);
    }
  });
});
