package mn.uziy.backend.pricing;

import org.jspecify.annotations.Nullable;

/** Outcome of {@link CampaignPricing#compute}; {@code error == null} means success. */
public record PricingResult(
        PricingMode mode,
        long budget,
        long targetViewers,
        long costPerViewer,
        long rewardPerViewer,
        int commissionPercent,
        long payable,
        long commissionTotal,
        long rewardsTotal,
        long unused,
        @Nullable PricingError error) {

    /** A campaign that rewards with vouchers alone: it reaches {@code viewers} people and moves no money. */
    public static PricingResult withoutMoney(long viewers) {
        return new PricingResult(PricingMode.VIEWERS, 0, viewers, 0, 0, 0, 0, 0, 0, 0, null);
    }

    public boolean ok() {
        return error == null;
    }
}
