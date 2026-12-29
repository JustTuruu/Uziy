import { Input } from "@uziy/ui";
import { VoucherTicket } from "@company/components/voucher-ticket";
import {
  MAX_DAYS_AHEAD,
  MAX_TERMS_LENGTH,
  MAX_TITLE_LENGTH,
  MIN_DAYS_AHEAD,
  marketDay,
  voucherOfferError,
  type VoucherFieldsValue,
} from "@company/lib/voucher";

/** What the voucher is for, where it can be used and until when, next to the ticket the viewer will get. */
export function VoucherOfferFields({
  value,
  onChange,
}: {
  value: VoucherFieldsValue;
  onChange: (next: VoucherFieldsValue) => void;
}) {
  // An untouched form is not "wrong" yet: the date is judged once it is picked.
  const dateError = value.title.trim() && value.validUntil ? voucherOfferError(value) : null;
  return (
    <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
      <div className="space-y-5">
        <Input
          label="Тасалбараар юу өгөх вэ"
          placeholder="Жишээ нь: 1 кофе үнэгүй"
          maxLength={MAX_TITLE_LENGTH}
          value={value.title}
          onChange={(e) => onChange({ ...value, title: e.target.value })}
        />
        <Input
          label="Хаана, хэрхэн ашиглах (заавал биш)"
          placeholder="Жишээ нь: Дурын салбарт, нэг удаа"
          maxLength={MAX_TERMS_LENGTH}
          value={value.terms}
          onChange={(e) => onChange({ ...value, terms: e.target.value })}
        />
        <Input
          type="date"
          label="Хэдийг хүртэл хүчинтэй"
          min={marketDay(MIN_DAYS_AHEAD)}
          max={marketDay(MAX_DAYS_AHEAD)}
          value={value.validUntil}
          onChange={(e) => onChange({ ...value, validUntil: e.target.value })}
          error={dateError ?? undefined}
        />
      </div>
      <div>
        <div className="mb-2 text-xs text-[var(--color-text-secondary)]">
          Судалгаа бөглөсөн хүн бүрд дугаартай тасалбар очно. Дугаарыг Uziy өөрөө үүсгэнэ.
        </div>
        <VoucherTicket
          title={value.title.trim() || "Тасалбараар юу өгөх вэ"}
          terms={value.terms.trim() || null}
          validUntil={value.validUntil}
          code={null}
        />
      </div>
    </div>
  );
}
