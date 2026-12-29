package mn.uziy.backend.voucher;

import static mn.uziy.backend.support.HttpAssertions.assertFailsWithHttp;
import static mn.uziy.backend.voucher.VoucherTestData.CLOCK;
import static mn.uziy.backend.voucher.VoucherTestData.CODE;
import static mn.uziy.backend.voucher.VoucherTestData.NOW;
import static mn.uziy.backend.voucher.VoucherTestData.TODAY;
import static mn.uziy.backend.voucher.VoucherTestData.voucher;
import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.util.Optional;
import mn.uziy.backend.common.event.DomainEventPublisher;
import mn.uziy.backend.domain.CampaignEntity;
import mn.uziy.backend.domain.CampaignRepository;
import mn.uziy.backend.domain.VoucherRepository;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

class CompanyVoucherServiceTest {

    private static final long COMPANY = 500L;

    private final VoucherRepository vouchers = mock(VoucherRepository.class);
    private final CampaignRepository campaigns = mock(CampaignRepository.class);
    private final DomainEventPublisher events = mock(DomainEventPublisher.class);
    private final CompanyVoucherService service =
            new CompanyVoucherServiceImpl(vouchers, campaigns, new VoucherMapper(), events, CLOCK);

    @Test
    void checkShowsTheVoucherAndChangesNothing() {
        when(vouchers.findOfCompany(COMPANY, CODE)).thenReturn(Optional.of(voucher(null, TODAY)));

        assertThat(service.check(COMPANY, "UZ 4827 1935").status()).isEqualTo(VoucherStatus.ACTIVE);
        verify(vouchers, never()).tryUse(COMPANY, CODE, NOW, TODAY);
    }

    @Test
    void anotherCompanysOrAnUnknownVoucherIsNotFound() {
        when(vouchers.findOfCompany(COMPANY, CODE)).thenReturn(Optional.empty());

        assertThat(assertFailsWithHttp(() -> service.check(COMPANY, CODE)).statusCode()).isEqualTo(HttpStatus.NOT_FOUND);
        assertThat(assertFailsWithHttp(() -> service.use(COMPANY, CODE)).statusCode()).isEqualTo(HttpStatus.NOT_FOUND);
    }

    @Test
    void aNumberThatCannotBeAVoucherIsRefusedBeforeTheDatabase() {
        var ex = assertFailsWithHttp(() -> service.check(COMPANY, "123"));

        assertThat(ex.statusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(ex.reason()).isEqualTo(CompanyVoucherServiceImpl.BAD_CODE);
        verifyNoInteractions(vouchers);
    }

    @Test
    void useMarksItUsedAndAnnouncesIt() {
        when(vouchers.tryUse(COMPANY, CODE, NOW, TODAY)).thenReturn(1);
        when(vouchers.findOfCompany(COMPANY, CODE)).thenReturn(Optional.of(voucher(NOW, TODAY)));

        assertThat(service.use(COMPANY, CODE).status()).isEqualTo(VoucherStatus.USED);
        verify(events).publish(new VoucherUsed(COMPANY, 7L));
    }

    @Test
    void aSecondUseAndAnExpiredVoucherSayWhy() {
        when(vouchers.findOfCompany(COMPANY, CODE)).thenReturn(Optional.of(voucher(NOW.minusDays(1), TODAY)),
                Optional.of(voucher(null, TODAY.minusDays(1))));

        var used = assertFailsWithHttp(() -> service.use(COMPANY, CODE));
        var expired = assertFailsWithHttp(() -> service.use(COMPANY, CODE));

        assertThat(used.statusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(used.reason()).isEqualTo(CompanyVoucherServiceImpl.ALREADY_USED);
        assertThat(expired.statusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(expired.reason()).isEqualTo(CompanyVoucherServiceImpl.EXPIRED);
        verify(events, never()).publish(any());
    }

    @Test
    void statsAreForTheOwnerOnly() {
        CampaignEntity c = new CampaignEntity();
        c.setCompanyId(COMPANY);
        when(campaigns.findById(7L)).thenReturn(Optional.of(c));
        when(vouchers.countByCampaignId(7L)).thenReturn(12L);
        when(vouchers.countByCampaignIdAndUsedAtIsNotNull(7L)).thenReturn(5L);

        assertThat(service.stats(COMPANY, 7L)).isEqualTo(new VoucherStatsDto(12, 5));
        assertThat(assertFailsWithHttp(() -> service.stats(501L, 7L)).statusCode()).isEqualTo(HttpStatus.FORBIDDEN);
    }
}
