package mn.uziy.backend.voucher;

import java.time.LocalDate;
import mn.uziy.backend.domain.VoucherDetails;

/** Derived, never stored: a voucher expires by the calendar, not by a job. */
public enum VoucherStatus {
    ACTIVE, USED, EXPIRED;

    static VoucherStatus of(VoucherDetails v, LocalDate today) {
        if (v.usedAt() != null) {
            return USED;
        }
        return v.validUntil().isBefore(today) ? EXPIRED : ACTIVE;
    }
}
