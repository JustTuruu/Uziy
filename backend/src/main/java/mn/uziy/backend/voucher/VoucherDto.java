package mn.uziy.backend.voucher;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import org.jspecify.annotations.Nullable;

/**
 * A voucher as its owner sees it.
 *
 * @param code       eight digits; clients print it as "UZ 1234 5678"
 * @param validUntil the last day it can be used
 */
public record VoucherDto(
        String code,
        String title,
        @Nullable String terms,
        String companyName,
        LocalDate validUntil,
        VoucherStatus status,
        OffsetDateTime issuedAt,
        @Nullable OffsetDateTime usedAt) {
}
