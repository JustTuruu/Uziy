import { formatDay } from "@shared/format";
import { formatVoucherCode } from "@company/lib/voucher";

/**
 * The voucher as a ticket: what it is worth on a coloured head, a tear line, then its date and number. The wizard shows
 * it as a live preview, the counter page as the result of a check. The app draws the viewer's own ticket.
 */
export function VoucherTicket({
  title,
  terms,
  validUntil,
  code,
  badge,
}: {
  title: string;
  terms: string | null;
  /** "2027-01-31"; empty while the company has not picked one. */
  validUntil: string;
  /** Bare digits; null in a preview, where nobody has a number yet. */
  code: string | null;
  badge?: React.ReactNode;
}) {
  return (
    <div className="w-full max-w-sm overflow-hidden rounded-2xl border border-[var(--color-divider)] bg-[var(--color-surface)]">
      <div className="bg-[var(--color-primary)] px-5 py-5 text-[var(--color-on-primary)]">
        <div className="text-xl font-bold break-words">{title}</div>
        {terms && <div className="mt-1 text-xs break-words">{terms}</div>}
      </div>
      <div className="flex items-center justify-between gap-3 px-5 py-4 text-xs">
        <span className="text-[var(--color-text-secondary)]">Хүчинтэй хугацаа</span>
        <span className="font-semibold text-[var(--color-text-primary)]">
          {validUntil ? `${formatDay(validUntil)} хүртэл` : "—"}
        </span>
      </div>
      <div className="relative" aria-hidden="true">
        <div className="mx-4 border-t-2 border-dashed border-[var(--color-divider)]" />
        <Notch side="left" />
        <Notch side="right" />
      </div>
      <div className="flex flex-wrap items-center justify-between gap-2 px-5 py-4">
        <span className="font-mono text-base font-bold tracking-wider text-[var(--color-text-primary)]">
          {code ? formatVoucherCode(code) : "UZ •••• ••••"}
        </span>
        {badge}
      </div>
    </div>
  );
}

/** Half a circle bitten out of the ticket's edge at the tear line. */
function Notch({ side }: { side: "left" | "right" }) {
  return (
    <span
      className={`absolute top-1/2 h-4 w-4 -translate-y-1/2 rounded-full border border-[var(--color-divider)] bg-[var(--color-background)] ${
        side === "left" ? "-left-2" : "-right-2"
      }`}
    />
  );
}
