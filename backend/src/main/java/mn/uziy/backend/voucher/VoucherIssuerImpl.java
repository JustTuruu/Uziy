package mn.uziy.backend.voucher;

import java.time.Clock;
import java.time.OffsetDateTime;
import java.time.temporal.ChronoUnit;
import java.util.Optional;
import mn.uziy.backend.common.ConflictException;
import mn.uziy.backend.common.MarketCalendar;
import mn.uziy.backend.common.Messages;
import mn.uziy.backend.common.event.DomainEventPublisher;
import mn.uziy.backend.domain.CampaignEntity;
import mn.uziy.backend.domain.UserEntity;
import mn.uziy.backend.domain.UserRepository;
import mn.uziy.backend.domain.VoucherDetails;
import mn.uziy.backend.domain.VoucherRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

@Service
class VoucherIssuerImpl implements VoucherIssuer {

    /** A clash needs a taken number out of 10^8, so running out of tries means something else is wrong. */
    static final int MAX_CODE_TRIES = 10;

    private final VoucherRepository vouchers;
    private final UserRepository users;
    private final VoucherCodeGenerator codes;
    private final VoucherMapper mapper;
    private final DomainEventPublisher events;
    private final Clock clock;

    VoucherIssuerImpl(VoucherRepository vouchers, UserRepository users, VoucherCodeGenerator codes,
                      VoucherMapper mapper, DomainEventPublisher events, Clock clock) {
        this.vouchers = vouchers;
        this.users = users;
        this.codes = codes;
        this.mapper = mapper;
        this.events = events;
        this.clock = clock;
    }

    @Override
    @Transactional(propagation = Propagation.MANDATORY)
    public Optional<VoucherDto> issueFor(CampaignEntity campaign, long userId) {
        if (!campaign.getRewardKind().givesVoucher()) {
            return Optional.empty();
        }
        OffsetDateTime now = OffsetDateTime.now(clock).truncatedTo(ChronoUnit.MICROS);
        String code = issueWithFreeCode(campaign.getId(), userId, now);
        events.publish(new VoucherIssued(userId, campaign.getId()));
        String companyName = users.findById(campaign.getCompanyId()).map(UserEntity::getCompanyName).orElse(null);
        return Optional.of(mapper.toViewerDto(new VoucherDetails(code, now, null, campaign.getId(),
                campaign.getTitle(), campaign.getVoucherTitle(), campaign.getVoucherTerms(),
                campaign.getVoucherValidUntil(), companyName), MarketCalendar.today(clock)));
    }

    private String issueWithFreeCode(long campaignId, long userId, OffsetDateTime now) {
        for (int i = 0; i < MAX_CODE_TRIES; i++) {
            String code = codes.next();
            if (vouchers.tryIssue(campaignId, userId, code, now) == 1) {
                return code;
            }
        }
        throw new ConflictException(Messages.BUSY);
    }
}
