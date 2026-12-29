package mn.uziy.backend.company;

import mn.uziy.backend.common.event.DomainEvent;

/** Raised when a company has created a campaign (it starts in PENDING, in the moderation queue). */
public record CampaignCreated(long campaignId, long companyId) implements DomainEvent {
}
