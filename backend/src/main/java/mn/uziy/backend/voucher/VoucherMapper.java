package mn.uziy.backend.voucher;

import java.time.LocalDate;
import mn.uziy.backend.domain.VoucherDetails;
import org.springframework.stereotype.Component;

/** Pattern: Mapper — voucher details to the viewer's and the company's view of them. */
@Component
class VoucherMapper {

    VoucherDto toViewerDto(VoucherDetails v, LocalDate today) {
        return new VoucherDto(v.code(), v.title(), v.terms(), v.companyName() == null ? "" : v.companyName(),
                v.validUntil(), VoucherStatus.of(v, today), v.issuedAt(), v.usedAt());
    }

    CompanyVoucherDto toCompanyDto(VoucherDetails v, LocalDate today) {
        return new CompanyVoucherDto(v.code(), v.title(), v.terms(), v.campaignId(), v.campaignTitle(),
                v.validUntil(), VoucherStatus.of(v, today), v.usedAt());
    }
}
