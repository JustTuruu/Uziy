package mn.uziy.backend.voucher;

import static mn.uziy.backend.support.HttpAssertions.assertFailsWithHttp;
import static mn.uziy.backend.voucher.VoucherTestData.CLOCK;
import static mn.uziy.backend.voucher.VoucherTestData.NOW;
import static mn.uziy.backend.voucher.VoucherTestData.TODAY;
import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.util.Optional;
import mn.uziy.backend.common.event.DomainEventPublisher;
import mn.uziy.backend.domain.CampaignEntity;
import mn.uziy.backend.domain.RewardKind;
import mn.uziy.backend.domain.UserEntity;
import mn.uziy.backend.domain.UserRepository;
import mn.uziy.backend.domain.VoucherRepository;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

class VoucherIssuerTest {

    private final VoucherRepository vouchers = mock(VoucherRepository.class);
    private final UserRepository users = mock(UserRepository.class);
    private final VoucherCodeGenerator codes = mock(VoucherCodeGenerator.class);
    private final DomainEventPublisher events = mock(DomainEventPublisher.class);
    private final VoucherIssuer issuer =
            new VoucherIssuerImpl(vouchers, users, codes, new VoucherMapper(), events, CLOCK);

    private static CampaignEntity coffeeCampaign() {
        CampaignEntity c = new CampaignEntity();
        c.setId(7L);
        c.setCompanyId(500L);
        c.setTitle("Кофены судалгаа");
        c.setRewardKind(RewardKind.VOUCHER);
        c.setVoucherTitle("1 кофе үнэгүй");
        c.setVoucherValidUntil(TODAY.plusDays(30));
        return c;
    }

    @Test
    void handsOutAFreshVoucherWithTheCompanysOffer() {
        UserEntity company = new UserEntity();
        company.setCompanyName("Кофе");
        when(users.findById(500L)).thenReturn(Optional.of(company));
        when(codes.next()).thenReturn("48271935");
        when(vouchers.tryIssue(7L, 42L, "48271935", NOW)).thenReturn(1);

        assertThat(issuer.issueFor(coffeeCampaign(), 42L)).contains(new VoucherDto("48271935", "1 кофе үнэгүй", null,
                "Кофе", TODAY.plusDays(30), VoucherStatus.ACTIVE, NOW, null));
        verify(events).publish(new VoucherIssued(42L, 7L));
    }

    @Test
    void drawsAnotherNumberWhenTheFirstIsTaken() {
        when(codes.next()).thenReturn("11111111", "22222222");
        when(vouchers.tryIssue(7L, 42L, "11111111", NOW)).thenReturn(0);
        when(vouchers.tryIssue(7L, 42L, "22222222", NOW)).thenReturn(1);

        assertThat(issuer.issueFor(coffeeCampaign(), 42L)).get().extracting(VoucherDto::code).isEqualTo("22222222");
    }

    @Test
    void givesUpCleanlyWhenNoNumberIsFree() {
        when(codes.next()).thenReturn("11111111");

        var ex = assertFailsWithHttp(() -> issuer.issueFor(coffeeCampaign(), 42L));

        assertThat(ex.statusCode()).isEqualTo(HttpStatus.CONFLICT);
        verify(vouchers, times(VoucherIssuerImpl.MAX_CODE_TRIES)).tryIssue(anyLong(), anyLong(), anyString(), any());
        verify(events, never()).publish(any());
    }

    @Test
    void aMoneyCampaignGivesNone() {
        CampaignEntity money = coffeeCampaign();
        money.setRewardKind(RewardKind.MONEY);

        assertThat(issuer.issueFor(money, 42L)).isEmpty();
        verifyNoInteractions(vouchers, events);
    }
}
