package mn.uziy.backend.voucher;

import mn.uziy.backend.common.event.DomainEvent;

/** Pattern: Observer — the company marked one of its vouchers used. */
public record VoucherUsed(long companyId, long campaignId) implements DomainEvent {
}
