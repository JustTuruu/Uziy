package mn.uziy.backend.voucher;

import java.util.List;
import mn.uziy.backend.security.Auth;
import mn.uziy.backend.security.JwtPrincipal;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/viewer/vouchers")
@PreAuthorize("hasRole('VIEWER')")
public class ViewerVoucherController {

    private final ViewerVoucherService vouchers;

    public ViewerVoucherController(ViewerVoucherService vouchers) {
        this.vouchers = vouchers;
    }

    @GetMapping
    public List<VoucherDto> list(@Auth JwtPrincipal principal) {
        return vouchers.listOwn(principal.userId());
    }
}
