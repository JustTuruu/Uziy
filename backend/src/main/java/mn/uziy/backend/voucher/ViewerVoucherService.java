package mn.uziy.backend.voucher;

import java.util.List;

/** The viewer's own vouchers. */
public interface ViewerVoucherService {

    /** Newest first, used and expired ones included. */
    List<VoucherDto> listOwn(long viewerId);
}
