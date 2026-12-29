import { CircleCheck } from "lucide-react";
import { Button, Card, CardBody } from "@uziy/ui";
import { Link } from "@shared/navigation";
import type { Campaign } from "@company/lib/api";
import { WAITING_FOR_APPROVAL } from "@company/lib/campaign-status";
import { campaignFunds } from "@shared/reward";

/**
 * Last step of the campaign wizard: the campaign is saved and waits for the admin. Nothing is paid here (owner,
 * 2026-12-26) — the company settles the agreed total with Uziy outside the app.
 */
export function CampaignSubmittedCard({ campaign }: { campaign: Campaign }) {
  return (
    <Card>
      <CardBody className="flex flex-col items-center gap-3 py-10 text-center">
        <CircleCheck size={40} className="text-[var(--color-success)]" />
        <div className="text-lg font-extrabold text-[var(--color-text-primary)]">
          Судалгаа шалгалтад илгээгдлээ
        </div>
        <div className="max-w-md text-sm text-[var(--color-text-secondary)]">{WAITING_FOR_APPROVAL}</div>
        <div className="font-mono text-sm text-[var(--color-text-primary)]">
          Нийт дүн: {campaignFunds(campaign).total}
        </div>
        <div className="mt-2 flex flex-wrap justify-center gap-2">
          <Link href={`/campaigns/${campaign.id}`}>
            <Button>Судалгаа руу очих</Button>
          </Link>
          <Link href="/campaigns">
            <Button variant="secondary">Бүх судалгаа</Button>
          </Link>
        </div>
      </CardBody>
    </Card>
  );
}
