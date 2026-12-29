package mn.uziy.backend.voucher;

import mn.uziy.backend.security.Auth;
import mn.uziy.backend.security.JwtPrincipal;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/company")
@PreAuthorize("hasRole('COMPANY')")
public class CompanyVoucherController {

    private final CompanyVoucherService vouchers;

    public CompanyVoucherController(CompanyVoucherService vouchers) {
        this.vouchers = vouchers;
    }

    @GetMapping("/vouchers/{code}")
    public CompanyVoucherDto check(@PathVariable("code") String code, @Auth JwtPrincipal principal) {
        return vouchers.check(principal.userId(), code);
    }

    @PostMapping("/vouchers/{code}/use")
    public CompanyVoucherDto use(@PathVariable("code") String code, @Auth JwtPrincipal principal) {
        return vouchers.use(principal.userId(), code);
    }

    @GetMapping("/campaigns/{id}/voucher-stats")
    public VoucherStatsDto stats(@PathVariable("id") long id, @Auth JwtPrincipal principal) {
        return vouchers.stats(principal.userId(), id);
    }
}
