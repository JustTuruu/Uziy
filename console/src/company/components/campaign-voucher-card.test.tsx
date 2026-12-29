import { render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { aVoucherCampaign } from "@shared/test/fixtures";
import { voucherApi } from "@company/lib/api";
import { CampaignVoucherCard } from "./campaign-voucher-card";

const voucher = aVoucherCampaign().voucher!;
const valueOf = (label: string) => screen.getByText(label).nextSibling;

afterEach(() => vi.restoreAllMocks());

describe("CampaignVoucherCard", () => {
  it("shows the offer and how many were handed out and used", async () => {
    const stats = vi.spyOn(voucherApi, "stats").mockResolvedValue({ issued: 50, used: 12 });
    render(<CampaignVoucherCard campaignId={7} voucher={voucher} />);

    expect(await screen.findByText("12")).toBeInTheDocument();
    expect(stats).toHaveBeenCalledWith(7);
    expect(valueOf("Олгосон")).toHaveTextContent("50");
    expect(valueOf("Үлдсэн")).toHaveTextContent("150");
    expect(valueOf("Хүчинтэй")).toHaveTextContent("2027.01.31 хүртэл");
    expect(screen.getByText("1 кофе үнэгүй")).toBeInTheDocument();
  });

  it("keeps the offer readable when the counts cannot be loaded", async () => {
    vi.spyOn(voucherApi, "stats").mockRejectedValue(new Error("x"));
    render(<CampaignVoucherCard campaignId={7} voucher={voucher} />);

    expect(await screen.findAllByText("—")).toHaveLength(2);
    expect(valueOf("Үлдсэн")).toHaveTextContent("150");
  });
});
