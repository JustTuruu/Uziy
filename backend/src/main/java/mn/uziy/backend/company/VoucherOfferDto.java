package mn.uziy.backend.company;

import java.time.LocalDate;
import org.jspecify.annotations.Nullable;

/** The voucher a campaign gives; {@code left} have not been handed out yet. */
public record VoucherOfferDto(String title, @Nullable String terms, LocalDate validUntil, int left) {
}
