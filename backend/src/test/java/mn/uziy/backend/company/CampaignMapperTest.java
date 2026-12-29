package mn.uziy.backend.company;

import static mn.uziy.backend.company.CompanyTestFixtures.sampleCampaign;
import static org.assertj.core.api.Assertions.assertThat;

import mn.uziy.backend.domain.CampaignEntity;
import mn.uziy.backend.domain.CampaignStatus;
import mn.uziy.backend.domain.TargetGender;
import org.junit.jupiter.api.Test;

class CampaignMapperTest {

    private final CampaignMapper mapper = new CampaignMapper();

    @Test
    void mapsEveryCampaignField() {
        CampaignEntity c = sampleCampaign(5L, 500L, CampaignStatus.PENDING);
        c.setVideoUrl("http://v");
        c.setHasVideo(true);

        CampaignDto dto = mapper.toDto(c);

        assertThat(dto.id()).isEqualTo(5L);
        assertThat(dto.title()).isEqualTo("T5");
        assertThat(dto.videoUrl()).isEqualTo("http://v");
        assertThat(dto.durationSeconds()).isEqualTo(30);
        assertThat(dto.hasVideo()).isTrue();
        assertThat(dto.targetGender()).isEqualTo(TargetGender.ALL);
        assertThat(dto.minAge()).isEqualTo(18);
        assertThat(dto.maxAge()).isEqualTo(45);
        assertThat(dto.targetCity()).isEqualTo("Улаанбаатар");
        assertThat(dto.totalBudget()).isEqualTo(1_000_000.0);
        assertThat(dto.remainingBudget()).isEqualTo(900_000.0);
        assertThat(dto.costPerView()).isEqualTo(1000.0);
        assertThat(dto.rewardPerUser()).isEqualTo(700.0);
        assertThat(dto.status()).isEqualTo(CampaignStatus.PENDING);
        assertThat(dto.targetViewers()).isEqualTo(1000);
        assertThat(dto.commissionPercent()).isEqualTo(30);
    }
}
