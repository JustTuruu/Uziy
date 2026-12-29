package mn.uziy.backend.voucher;

import mn.uziy.backend.common.event.DomainEvent;

/** Pattern: Observer — raised inside the reward transaction. The number itself is never logged. */
public record VoucherIssued(long userId, long campaignId) implements DomainEvent {
}
