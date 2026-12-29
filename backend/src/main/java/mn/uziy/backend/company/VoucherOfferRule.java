package mn.uziy.backend.company;

import java.time.LocalDate;
import mn.uziy.backend.common.BadRequestException;
import mn.uziy.backend.domain.RewardKind;

/** What a campaign that gives vouchers must say about them. Mirrored by the console's {@code company/lib/voucher.ts}. */
final class VoucherOfferRule {

    /** Time for the approval and for the first viewers to actually use what they got. */
    static final int MIN_DAYS_AHEAD = 7;
    static final int MAX_DAYS_AHEAD = 730;
    static final int MAX_VOUCHERS = 1_000_000;

    static final String OFFER_REQUIRED = "Тасалбараар юу өгөхөө бичнэ үү";
    static final String OFFER_NOT_EXPECTED = "Зөвхөн мөнгөн урамшуулалтай судалгаанд тасалбар нэмэхгүй";
    static final String VALIDITY = "Тасалбарын хүчинтэй хугацаа өнөөдрөөс хойш " + MIN_DAYS_AHEAD + "–"
            + MAX_DAYS_AHEAD + " хоногийн дотор байх ёстой";
    static final String NO_MONEY = "Зөвхөн тасалбартай судалгаанд төсөв, мөнгөн урамшуулал оруулахгүй";
    static final String COUNT = "Тасалбарын тоо 1–1,000,000 байх ёстой";

    private VoucherOfferRule() {
    }

    static void check(CreateCampaignReq req, LocalDate today) {
        RewardKind kind = req.rewardKind();
        CreateCampaignReq.NewVoucher offer = req.voucher();
        if (!kind.givesVoucher()) {
            if (offer != null) {
                throw new BadRequestException(OFFER_NOT_EXPECTED);
            }
            return;
        }
        if (offer == null) {
            throw new BadRequestException(OFFER_REQUIRED);
        }
        LocalDate until = offer.validUntil();
        if (until.isBefore(today.plusDays(MIN_DAYS_AHEAD)) || until.isAfter(today.plusDays(MAX_DAYS_AHEAD))) {
            throw new BadRequestException(VALIDITY);
        }
        if (!kind.paysMoney()) {
            checkVoucherOnly(req);
        }
    }

    private static void checkVoucherOnly(CreateCampaignReq req) {
        if (req.totalBudget() != null || req.rewardPerUser() != null) {
            throw new BadRequestException(NO_MONEY);
        }
        Integer count = req.targetViewers();
        if (count == null || count < 1 || count > MAX_VOUCHERS) {
            throw new BadRequestException(COUNT);
        }
    }
}
