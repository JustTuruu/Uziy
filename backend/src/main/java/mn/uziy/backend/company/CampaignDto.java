package mn.uziy.backend.company;

import java.time.OffsetDateTime;
import mn.uziy.backend.domain.CampaignStatus;
import mn.uziy.backend.domain.RewardKind;
import mn.uziy.backend.domain.TargetGender;
import org.jspecify.annotations.Nullable;

/**
 * @param totalBudget       the agreed total (= payable P), whole ₮; settled outside the app
 * @param costPerView       C — what one viewer costs the company (reward + platform commission)
 * @param rewardPerUser     R — what one viewer receives
 * @param targetViewers     N — viewers the budget buys
 * @param commissionPercent commission snapshot at creation; null for legacy (pre-V5) campaigns and
 *                          for voucher-only ones (they carry no money: every amount is 0)
 * @param voucher           set exactly when {@code rewardKind} gives a voucher
 */
public record CampaignDto(
        long id,
        String title,
        String videoUrl,
        int durationSeconds,
        boolean hasVideo,
        TargetGender targetGender,
        int minAge,
        int maxAge,
        String targetCity,
        double totalBudget,
        double remainingBudget,
        double costPerView,
        double rewardPerUser,
        CampaignStatus status,
        OffsetDateTime createdAt,
        @Nullable Integer targetViewers,
        @Nullable Integer commissionPercent,
        @Nullable String thumbnailUrl,
        RewardKind rewardKind,
        @Nullable VoucherOfferDto voucher) {
}
