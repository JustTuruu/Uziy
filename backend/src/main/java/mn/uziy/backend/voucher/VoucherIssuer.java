package mn.uziy.backend.voucher;

import java.util.Optional;
import mn.uziy.backend.domain.CampaignEntity;

/** The reward flow's port: hands out a campaign's voucher. */
public interface VoucherIssuer {

    /**
     * The viewer's new voucher, or empty when the campaign gives none. Must run inside the reward transaction, after
     * the campaign's count was taken down.
     */
    Optional<VoucherDto> issueFor(CampaignEntity campaign, long userId);
}
