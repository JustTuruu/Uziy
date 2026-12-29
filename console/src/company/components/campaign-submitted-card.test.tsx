import { render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { WAITING_FOR_APPROVAL } from "@company/lib/campaign-status";
import { formatTugrik } from "@company/lib/utils";
import { aCampaign } from "@shared/test/fixtures";
import { CampaignSubmittedCard } from "./campaign-submitted-card";

describe("<CampaignSubmittedCard>", () => {
  it("says what happens next, shows the server's total and never asks for a payment", () => {
    render(<CampaignSubmittedCard campaign={aCampaign({ id: 7, status: "PENDING", totalBudget: 999_570 })} />);

    expect(screen.getByText("Судалгаа шалгалтад илгээгдлээ")).toBeInTheDocument();
    expect(screen.getByText(WAITING_FOR_APPROVAL)).toBeInTheDocument();
    expect(screen.getByText(`Нийт дүн: ${formatTugrik(999_570)}`)).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: /Төлөх/ })).not.toBeInTheDocument();
  });

  it("leads to the campaign and to the list", () => {
    render(<CampaignSubmittedCard campaign={aCampaign({ id: 7 })} />);

    expect(screen.getByRole("link", { name: "Судалгаа руу очих" })).toHaveAttribute("href", "/campaigns/7");
    expect(screen.getByRole("link", { name: "Бүх судалгаа" })).toHaveAttribute("href", "/campaigns");
  });
});
