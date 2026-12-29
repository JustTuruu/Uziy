package mn.uziy.backend.viewer;

import java.time.OffsetDateTime;
import org.jspecify.annotations.Nullable;

/** One row of the viewer's watch history: what was completed, for whom, when, and the reward (money, a voucher or both). */
public record ViewHistoryItemDto(
        long campaignId,
        String title,
        String companyName,
        double rewardPaid,
        OffsetDateTime watchedAt,
        @Nullable String voucherTitle) {
}
