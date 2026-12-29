package mn.uziy.backend.voucher;

/** The company's counter: it checks a customer's voucher and uses it up. Other companies' vouchers do not exist. */
public interface CompanyVoucherService {

    CompanyVoucherDto check(long companyId, String typedCode);

    /** Marks an ACTIVE voucher used, exactly once; 409 with the reason when it is used or expired. */
    CompanyVoucherDto use(long companyId, String typedCode);

    VoucherStatsDto stats(long companyId, long campaignId);
}
