import { useEffect, useState } from "react";
import { Card, CardBody, CardHeader } from "@uziy/ui";
import { voucherApi, type Campaign, type VoucherStats } from "@company/lib/api";
import { formatDay, formatNumber } from "@company/lib/utils";

/** The voucher this campaign gives, and how many were handed out and used so far. */
export function CampaignVoucherCard({
  campaignId,
  voucher,
}: {
  campaignId: number;
  voucher: NonNullable<Campaign["voucher"]>;
}) {
  const [stats, setStats] = useState<VoucherStats | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    voucherApi
      .stats(campaignId)
      .then(setStats)
      .catch(() => setFailed(true));
  }, [campaignId]);

  const count = (n: number | undefined) => (n === undefined ? (failed ? "—" : "…") : formatNumber(n));

  return (
    <Card>
      <CardHeader title="Тасалбар" description={voucher.title} />
      <CardBody className="space-y-3 text-sm">
        {voucher.terms && <p className="text-xs text-[var(--color-text-secondary)]">{voucher.terms}</p>}
        <dl className="space-y-2">
          <Row label="Хүчинтэй" value={`${formatDay(voucher.validUntil)} хүртэл`} />
          <Row label="Олгосон" value={count(stats?.issued)} />
          <Row label="Ашигласан" value={count(stats?.used)} />
          <Row label="Үлдсэн" value={formatNumber(voucher.left)} />
        </dl>
      </CardBody>
    </Card>
  );
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex items-center justify-between">
      <dt className="text-[var(--color-text-secondary)]">{label}</dt>
      <dd className="font-mono text-[var(--color-text-primary)]">{value}</dd>
    </div>
  );
}
