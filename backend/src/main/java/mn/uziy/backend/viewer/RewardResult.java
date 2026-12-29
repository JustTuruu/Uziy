package mn.uziy.backend.viewer;

import mn.uziy.backend.voucher.VoucherDto;
import org.jspecify.annotations.Nullable;

/**
 * @param rewardPaid ₮ credited; 0 when the campaign rewards with a voucher only
 * @param voucher    the voucher just handed out; null when the campaign gives none
 */
public record RewardResult(double rewardPaid, double newBalance, @Nullable VoucherDto voucher) {
}
