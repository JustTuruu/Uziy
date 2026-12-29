package mn.uziy.backend.voucher;

import java.time.Clock;
import java.time.LocalDate;
import java.util.List;
import mn.uziy.backend.common.MarketCalendar;
import mn.uziy.backend.domain.VoucherRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
class ViewerVoucherServiceImpl implements ViewerVoucherService {

    private final VoucherRepository vouchers;
    private final VoucherMapper mapper;
    private final Clock clock;

    ViewerVoucherServiceImpl(VoucherRepository vouchers, VoucherMapper mapper, Clock clock) {
        this.vouchers = vouchers;
        this.mapper = mapper;
        this.clock = clock;
    }

    @Override
    @Transactional(readOnly = true)
    public List<VoucherDto> listOwn(long viewerId) {
        LocalDate today = MarketCalendar.today(clock);
        return vouchers.findAllOfViewer(viewerId).stream().map(v -> mapper.toViewerDto(v, today)).toList();
    }
}
