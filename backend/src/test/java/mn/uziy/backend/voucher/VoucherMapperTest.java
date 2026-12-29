package mn.uziy.backend.voucher;

import static mn.uziy.backend.voucher.VoucherTestData.NOW;
import static mn.uziy.backend.voucher.VoucherTestData.TODAY;
import static mn.uziy.backend.voucher.VoucherTestData.voucher;
import static org.assertj.core.api.Assertions.assertThat;

import java.util.Arrays;
import java.lang.reflect.RecordComponent;
import mn.uziy.backend.domain.VoucherDetails;
import org.junit.jupiter.api.Test;

class VoucherMapperTest {

    private final VoucherMapper mapper = new VoucherMapper();

    @Test
    void theStatusFollowsTheCalendarAndTheUse() {
        assertThat(mapper.toViewerDto(voucher(null, TODAY), TODAY).status())
                .as("still good on its last day").isEqualTo(VoucherStatus.ACTIVE);
        assertThat(mapper.toViewerDto(voucher(null, TODAY.minusDays(1)), TODAY).status())
                .isEqualTo(VoucherStatus.EXPIRED);
        assertThat(mapper.toViewerDto(voucher(NOW, TODAY.minusDays(1)), TODAY).status())
                .as("used stays used after the date").isEqualTo(VoucherStatus.USED);
    }

    @Test
    void theViewerSeesTheOfferAndTheCompany() {
        VoucherDto dto = mapper.toViewerDto(voucher(null, TODAY), TODAY);

        assertThat(dto).isEqualTo(new VoucherDto("48271935", "1 кофе үнэгүй", "Дурын салбарт", "Кофе", TODAY,
                VoucherStatus.ACTIVE, NOW.minusDays(3), null));
    }

    @Test
    void aCompanyWithoutANameIsBlankNotNull() {
        VoucherDetails v = new VoucherDetails("48271935", NOW, null, 7L, "T", "V", null, TODAY, null);

        assertThat(mapper.toViewerDto(v, TODAY).companyName()).isEmpty();
    }

    @Test
    void theCompanyLearnsNothingAboutTheViewer() {
        assertThat(Arrays.stream(CompanyVoucherDto.class.getRecordComponents()).map(RecordComponent::getName))
                .containsExactly("code", "title", "terms", "campaignId", "campaignTitle", "validUntil", "status",
                        "usedAt");
    }
}
