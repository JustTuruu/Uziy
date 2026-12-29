package mn.uziy.backend.guest;

import static mn.uziy.backend.viewer.ViewerTestData.sampleCampaign;
import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import mn.uziy.backend.domain.CampaignRepository;
import mn.uziy.backend.domain.UserEntity;
import mn.uziy.backend.domain.UserRepository;
import mn.uziy.backend.viewer.FeedItemDto;
import mn.uziy.backend.viewer.FeedItemMapper;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.PageRequest;

class GuestFeedServiceTest {

    /** 17:30 UTC is already the next day in Ulaanbaatar. */
    private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-12-26T17:30:00Z"), ZoneOffset.UTC);
    private static final LocalDate TODAY = LocalDate.of(2026, 12, 27);

    private final CampaignRepository campaigns = mock(CampaignRepository.class);
    private final UserRepository users = mock(UserRepository.class);
    private final GuestFeedServiceImpl service = new GuestFeedServiceImpl(campaigns, users, new FeedItemMapper(), CLOCK);

    private static UserEntity company(String name) {
        UserEntity company = new UserEntity();
        company.setId(500L);
        company.setCompanyName(name);
        return company;
    }

    @Test
    void returnsTheSampleWithCompanyNamesAndNoVideoUrl() {
        var campaign = sampleCampaign(1);
        campaign.setVideoUrl("https://cdn/secret.m3u8");
        when(campaigns.findPayableNewestFirst(TODAY, PageRequest.ofSize(GuestFeedService.SAMPLE_SIZE)))
                .thenReturn(List.of(campaign));
        when(users.findAllById(List.of(500L))).thenReturn(List.of(company("MobiCom")));

        List<FeedItemDto> feed = service.sampleFeed();

        assertThat(feed).hasSize(1);
        assertThat(feed.get(0).companyName()).isEqualTo("MobiCom");
        assertThat(feed.get(0).videoUrl()).isEmpty();
        assertThat(feed.get(0).rewardPerUser()).isEqualTo(700.0);
    }

    @Test
    void isEmptyWhenNoCampaignCanPayOut() {
        when(campaigns.findPayableNewestFirst(TODAY, PageRequest.ofSize(GuestFeedService.SAMPLE_SIZE)))
                .thenReturn(List.of());

        assertThat(service.sampleFeed()).isEmpty();
    }

    @Test
    void usesAnEmptyCompanyNameWhenTheCompanyHasNone() {
        when(campaigns.findPayableNewestFirst(TODAY, PageRequest.ofSize(GuestFeedService.SAMPLE_SIZE)))
                .thenReturn(List.of(sampleCampaign(1)));
        when(users.findAllById(List.of(500L))).thenReturn(List.of(company(null)));

        assertThat(service.sampleFeed().get(0).companyName()).isEmpty();
    }
}
