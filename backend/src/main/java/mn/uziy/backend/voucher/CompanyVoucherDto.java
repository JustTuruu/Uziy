package mn.uziy.backend.voucher;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import org.jspecify.annotations.Nullable;

/** A voucher as the company that honours it sees it: nothing about the viewer who holds it. */
public record CompanyVoucherDto(
        String code,
        String title,
        @Nullable String terms,
        long campaignId,
        String campaignTitle,
        LocalDate validUntil,
        VoucherStatus status,
        @Nullable OffsetDateTime usedAt) {
}
