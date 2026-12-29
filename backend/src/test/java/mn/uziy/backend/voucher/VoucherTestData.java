package mn.uziy.backend.voucher;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import mn.uziy.backend.domain.VoucherDetails;

final class VoucherTestData {

    static final Clock CLOCK = Clock.fixed(Instant.parse("2026-12-26T10:00:00Z"), ZoneOffset.UTC);
    static final LocalDate TODAY = LocalDate.of(2026, 12, 26);
    static final OffsetDateTime NOW = OffsetDateTime.now(CLOCK);
    static final String CODE = "48271935";

    private VoucherTestData() {
    }

    static VoucherDetails voucher(OffsetDateTime usedAt, LocalDate validUntil) {
        return new VoucherDetails(CODE, NOW.minusDays(3), usedAt, 7L, "Кофены судалгаа", "1 кофе үнэгүй",
                "Дурын салбарт", validUntil, "Кофе");
    }
}
