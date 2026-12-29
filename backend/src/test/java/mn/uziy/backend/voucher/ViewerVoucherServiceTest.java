package mn.uziy.backend.voucher;

import static mn.uziy.backend.voucher.VoucherTestData.CLOCK;
import static mn.uziy.backend.voucher.VoucherTestData.TODAY;
import static mn.uziy.backend.voucher.VoucherTestData.voucher;
import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.util.List;
import mn.uziy.backend.domain.VoucherRepository;
import org.junit.jupiter.api.Test;

class ViewerVoucherServiceTest {

    private final VoucherRepository vouchers = mock(VoucherRepository.class);

    @Test
    void listsTheViewersOwnVouchersInOrderWithTheirStatus() {
        when(vouchers.findAllOfViewer(42L))
                .thenReturn(List.of(voucher(null, TODAY), voucher(null, TODAY.minusDays(1))));

        assertThat(new ViewerVoucherServiceImpl(vouchers, new VoucherMapper(), CLOCK).listOwn(42L))
                .extracting(VoucherDto::status).containsExactly(VoucherStatus.ACTIVE, VoucherStatus.EXPIRED);
    }
}
