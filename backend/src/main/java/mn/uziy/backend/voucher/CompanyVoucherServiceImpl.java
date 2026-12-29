package mn.uziy.backend.voucher;

import java.time.Clock;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.temporal.ChronoUnit;
import mn.uziy.backend.common.BadRequestException;
import mn.uziy.backend.common.ConflictException;
import mn.uziy.backend.common.MarketCalendar;
import mn.uziy.backend.common.NotFoundException;
import mn.uziy.backend.common.event.DomainEventPublisher;
import mn.uziy.backend.company.OwnedCampaigns;
import mn.uziy.backend.domain.CampaignRepository;
import mn.uziy.backend.domain.VoucherRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
class CompanyVoucherServiceImpl implements CompanyVoucherService {

    static final String BAD_CODE = "Тасалбарын дугаар 8 оронтой тоо байх ёстой";
    static final String NOT_FOUND = "Ийм дугаартай тасалбар танай компанид алга байна";
    static final String ALREADY_USED = "Энэ тасалбарыг аль хэдийн ашигласан байна";
    static final String EXPIRED = "Энэ тасалбарын хугацаа дууссан байна";

    private final VoucherRepository vouchers;
    private final CampaignRepository campaigns;
    private final VoucherMapper mapper;
    private final DomainEventPublisher events;
    private final Clock clock;

    CompanyVoucherServiceImpl(VoucherRepository vouchers, CampaignRepository campaigns, VoucherMapper mapper,
                              DomainEventPublisher events, Clock clock) {
        this.vouchers = vouchers;
        this.campaigns = campaigns;
        this.mapper = mapper;
        this.events = events;
        this.clock = clock;
    }

    @Override
    @Transactional(readOnly = true)
    public CompanyVoucherDto check(long companyId, String typedCode) {
        return find(companyId, parsed(typedCode));
    }

    @Override
    @Transactional
    public CompanyVoucherDto use(long companyId, String typedCode) {
        String code = parsed(typedCode);
        LocalDate today = MarketCalendar.today(clock);
        OffsetDateTime now = OffsetDateTime.now(clock).truncatedTo(ChronoUnit.MICROS);
        boolean usedNow = vouchers.tryUse(companyId, code, now, today) == 1;
        CompanyVoucherDto voucher = find(companyId, code);
        if (!usedNow) {
            throw new ConflictException(voucher.status() == VoucherStatus.EXPIRED ? EXPIRED : ALREADY_USED);
        }
        events.publish(new VoucherUsed(companyId, voucher.campaignId()));
        return voucher;
    }

    @Override
    @Transactional(readOnly = true)
    public VoucherStatsDto stats(long companyId, long campaignId) {
        OwnedCampaigns.owned(campaigns, companyId, campaignId);
        return new VoucherStatsDto(vouchers.countByCampaignId(campaignId),
                vouchers.countByCampaignIdAndUsedAtIsNotNull(campaignId));
    }

    private CompanyVoucherDto find(long companyId, String code) {
        return vouchers.findOfCompany(companyId, code)
                .map(v -> mapper.toCompanyDto(v, MarketCalendar.today(clock)))
                .orElseThrow(() -> new NotFoundException(NOT_FOUND));
    }

    private static String parsed(String typedCode) {
        return VoucherCode.parse(typedCode).orElseThrow(() -> new BadRequestException(BAD_CODE));
    }
}
