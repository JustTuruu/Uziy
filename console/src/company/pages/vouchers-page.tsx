import { useRouter } from "@shared/navigation";
import { useRef, useState } from "react";
import { Check, Search } from "lucide-react";
import { VoucherTicket } from "@company/components/voucher-ticket";
import { Badge, Button, Card, CardBody, CardHeader, Input, PageHeader } from "@uziy/ui";
import { ApiError, auth, voucherApi, type CompanyVoucher } from "@company/lib/api";
import { formatDate } from "@company/lib/utils";
import { VOUCHER_STATUS, parseVoucherCode } from "@company/lib/voucher";

const BAD_CODE = "Тасалбарын дугаар 8 оронтой тоо байна. Жишээ нь: UZ 4827 1935";

/**
 * The company's counter: a customer shows a ticket, the clerk types or scans its number, sees what it is worth and uses
 * it up. A scanner types the number and presses Enter, so the field is a form that keeps its focus.
 */
export default function VouchersPage() {
  const router = useRouter();
  const [typed, setTyped] = useState("");
  const [voucher, setVoucher] = useState<CompanyVoucher | null>(null);
  /** True once this page itself used the shown voucher: the clerk may hand the goods over. */
  const [justUsed, setJustUsed] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const field = useRef<HTMLInputElement>(null);

  const run = async (action: () => Promise<CompanyVoucher>, used: boolean) => {
    setBusy(true);
    setError(null);
    try {
      setVoucher(await action());
      setJustUsed(used);
      setTyped("");
    } catch (e) {
      if (e instanceof ApiError && (e.status === 401 || e.status === 403)) {
        auth.clear();
        router.replace("/login");
        return;
      }
      setVoucher(null);
      setJustUsed(false);
      setError(e instanceof Error ? e.message : "Алдаа гарлаа");
    } finally {
      setBusy(false);
      field.current?.focus();
    }
  };

  const check = (event: React.FormEvent) => {
    event.preventDefault();
    if (busy) return;
    const code = parseVoucherCode(typed);
    if (code === null) {
      setVoucher(null);
      setError(BAD_CODE);
      return;
    }
    void run(() => voucherApi.check(code), false);
  };

  return (
    <>
      <PageHeader title="Тасалбар" description="Үйлчлүүлэгчийн үзүүлсэн тасалбарыг шалгаж, ашигласнаар тэмдэглэнэ" />

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <Card>
          <CardHeader title="Дугаар шалгах" description="Дугаарыг бичих эсвэл зураасан кодыг уншуулна уу" />
          <CardBody>
            <form onSubmit={check} className="space-y-4">
              <Input
                ref={field}
                label="Тасалбарын дугаар"
                placeholder="UZ 4827 1935"
                autoComplete="off"
                autoFocus
                value={typed}
                onChange={(e) => setTyped(e.target.value)}
                className="font-mono text-base"
              />
              <Button type="submit" leftIcon={<Search size={16} />} disabled={busy || !typed.trim()}>
                Шалгах
              </Button>
            </form>
            {error && (
              <div
                role="alert"
                className="mt-4 rounded-lg border border-[var(--color-danger)]/40 bg-[color-mix(in_oklab,var(--color-danger)_10%,transparent)] px-3 py-2 text-xs text-[var(--color-danger)]"
              >
                {error}
              </div>
            )}
          </CardBody>
        </Card>

        <div aria-live="polite">
          {voucher && (
            <div className="space-y-4">
              <VoucherTicket
                title={voucher.title}
                terms={voucher.terms}
                validUntil={voucher.validUntil}
                code={voucher.code}
                badge={
                  <Badge tone={VOUCHER_STATUS[voucher.status].tone}>{VOUCHER_STATUS[voucher.status].label}</Badge>
                }
              />
              <VoucherVerdict voucher={voucher} justUsed={justUsed} />
              {voucher.status === "ACTIVE" && (
                <Button
                  variant="success"
                  leftIcon={<Check size={16} />}
                  disabled={busy}
                  onClick={() => run(() => voucherApi.use(voucher.code), true)}
                >
                  Ашигласан болгох
                </Button>
              )}
            </div>
          )}
        </div>
      </div>
    </>
  );
}

/** What the clerk should do next, in one sentence. */
function VoucherVerdict({ voucher, justUsed }: { voucher: CompanyVoucher; justUsed: boolean }) {
  const text = justUsed
    ? "Амжилттай ашиглалаа. Үйлчлүүлэгчид өгч болно."
    : voucher.status === "ACTIVE"
      ? `«${voucher.campaignTitle}» судалгааны тасалбар. Өгөхийн өмнө доорх товчийг дарна уу.`
      : voucher.status === "USED"
        ? `Энэ тасалбарыг ${voucher.usedAt ? formatDate(voucher.usedAt) : "өмнө нь"} ашигласан байна. Дахин өгөхгүй.`
        : "Энэ тасалбарын хугацаа дууссан байна.";
  return <p className="text-sm text-[var(--color-text-secondary)]">{text}</p>;
}
