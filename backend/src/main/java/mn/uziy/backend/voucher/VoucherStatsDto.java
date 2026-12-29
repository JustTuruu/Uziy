package mn.uziy.backend.voucher;

/** How many of a campaign's vouchers were handed out, and how many of those were used. */
public record VoucherStatsDto(long issued, long used) {
}
