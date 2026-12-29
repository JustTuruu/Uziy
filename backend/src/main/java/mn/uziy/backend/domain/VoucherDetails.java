package mn.uziy.backend.domain;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import org.jspecify.annotations.Nullable;

/** A voucher joined with its campaign's offer and the company's name. */
public record VoucherDetails(
        String code,
        OffsetDateTime issuedAt,
        @Nullable OffsetDateTime usedAt,
        long campaignId,
        String campaignTitle,
        String title,
        @Nullable String terms,
        LocalDate validUntil,
        @Nullable String companyName) {
}
