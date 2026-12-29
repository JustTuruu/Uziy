package mn.uziy.backend.viewer;

import org.jspecify.annotations.Nullable;

/**
 * @param rewardPerUser 0 when the campaign gives a voucher only
 * @param voucherTitle  what the voucher is for; null when the campaign gives none
 */
public record FeedItemDto(
        long id,
        String title,
        String videoUrl,
        @Nullable String thumbnailUrl,
        int durationSeconds,
        boolean hasVideo,
        double rewardPerUser,
        String companyName,
        @Nullable String voucherTitle) {
}
