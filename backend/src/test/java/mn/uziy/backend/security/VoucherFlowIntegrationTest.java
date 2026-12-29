package mn.uziy.backend.security;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import java.time.Clock;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import mn.uziy.backend.common.MarketCalendar;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

/** Vouchers over real HTTP and Postgres: offer → approval → answer → voucher → one use, and nothing twice. */
class VoucherFlowIntegrationTest extends AbstractApiIntegrationTest {

    private static LocalDate today() {
        return MarketCalendar.today(Clock.systemUTC());
    }

    private ResultActions create(long company, String reward) throws Exception {
        return mvc.perform(post("/company/campaigns").header("Authorization", bearer(company))
                .contentType(MediaType.APPLICATION_JSON).content("""
                        {"title":"Кофены судалгаа","hasVideo":false,%s,
                         "questions":[{"prompt":"Кофе уудаг уу?","type":"SINGLE_CHOICE","options":["Тийм","Үгүй"]}]}
                        """.formatted(reward)));
    }

    private static String offer() {
        return "\"voucher\":{\"title\":\"1 кофе үнэгүй\",\"terms\":\"Дурын салбарт\",\"validUntil\":\""
                + today().plusDays(30) + "\"}";
    }

    /** A running voucher campaign with {@code count} vouchers. */
    private long approvedVoucherCampaign(long company, int count) throws Exception {
        String json = create(company, "\"rewardKind\":\"VOUCHER\",\"targetViewers\":" + count + "," + offer())
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("PENDING"))
                .andExpect(jsonPath("$.totalBudget").value(0.0))
                .andExpect(jsonPath("$.voucher.left").value(count))
                .andReturn().getResponse().getContentAsString();
        long id = ((Number) JsonPath.read(json, "$.id")).longValue();
        mvc.perform(patch("/admin/campaigns/" + id + "/moderate").param("decision", "ACTIVE")
                .header("Authorization", bearer(admin()))).andExpect(status().isOk());
        return id;
    }

    private ResultActions answer(long viewer, long campaign) throws Exception {
        Long question = jdbc.queryForObject("SELECT id FROM survey_questions WHERE campaign_id = ?", Long.class, campaign);
        return mvc.perform(post("/viewer/campaigns/" + campaign + "/submit").header("Authorization", bearer(viewer))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"answers\":[{\"questionId\":" + question + ",\"answerJson\":\"\\\"Тийм\\\"\"}]}"));
    }

    private int use(long company, String code) throws Exception {
        return mvc.perform(post("/company/vouchers/" + code + "/use").header("Authorization", bearer(company)))
                .andReturn().getResponse().getStatus();
    }

    @Test
    void aViewerEarnsAVoucherAndTheCompanyUsesItExactlyOnce() throws Exception {
        long company = company();
        long viewer = viewer(0);
        long campaign = approvedVoucherCampaign(company, 5);

        mvc.perform(get("/viewer/feed").header("Authorization", bearer(viewer)))
                .andExpect(jsonPath("$[?(@.id == " + campaign + ")].voucherTitle").value("1 кофе үнэгүй"));
        String result = answer(viewer, campaign).andExpect(status().isOk())
                .andExpect(jsonPath("$.rewardPaid").value(0.0))
                .andExpect(jsonPath("$.voucher.status").value("ACTIVE"))
                .andExpect(jsonPath("$.voucher.companyName").value("AuditCo"))
                .andReturn().getResponse().getContentAsString();
        String code = JsonPath.read(result, "$.voucher.code");
        assertThat(balanceOf(viewer)).isZero();
        answer(viewer, campaign).andExpect(status().isConflict());

        mvc.perform(get("/viewer/vouchers").header("Authorization", bearer(viewer)))
                .andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].code").value(code));
        mvc.perform(get("/viewer/vouchers").header("Authorization", bearer(viewer(0))))
                .andExpect(jsonPath("$.length()").value(0));

        long stranger = company();
        assertThat(use(stranger, code)).as("another company").isEqualTo(404);
        mvc.perform(get("/company/vouchers/UZ " + code).header("Authorization", bearer(company)))
                .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("ACTIVE"));
        assertThat(use(company, code)).isEqualTo(200);
        assertThat(use(company, code)).as("second use").isEqualTo(409);
        mvc.perform(get("/viewer/vouchers").header("Authorization", bearer(viewer)))
                .andExpect(jsonPath("$[0].status").value("USED"));
        mvc.perform(get("/company/campaigns/" + campaign + "/voucher-stats").header("Authorization", bearer(company)))
                .andExpect(jsonPath("$.issued").value(1)).andExpect(jsonPath("$.used").value(1));
        mvc.perform(get("/company/campaigns/" + campaign + "/voucher-stats").header("Authorization", bearer(stranger)))
                .andExpect(status().isForbidden());
    }

    @Test
    void moneyAndVoucherGivesBoth() throws Exception {
        long company = company();
        long viewer = viewer(0);
        String json = create(company, "\"rewardKind\":\"MONEY_AND_VOUCHER\",\"totalBudget\":100000,\"targetViewers\":100,"
                + offer()).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        long campaign = ((Number) JsonPath.read(json, "$.id")).longValue();
        mvc.perform(patch("/admin/campaigns/" + campaign + "/moderate").param("decision", "ACTIVE")
                .param("commissionPercent", "40").header("Authorization", bearer(admin()))).andExpect(status().isOk());

        answer(viewer, campaign).andExpect(status().isOk()).andExpect(jsonPath("$.rewardPaid").value(600.0))
                .andExpect(jsonPath("$.voucher.title").value("1 кофе үнэгүй"));

        assertThat(balanceOf(viewer)).isEqualTo(600.0);
    }

    @Test
    void neverHandsOutMoreVouchersThanTheCompanyOfferedEvenUnderARace() throws Exception {
        long company = company();
        long campaign = approvedVoucherCampaign(company, 2);
        List<Callable<Integer>> calls = new ArrayList<>();
        for (int i = 0; i < 6; i++) {
            long viewer = viewer(0);
            calls.add(() -> answer(viewer, campaign).andReturn().getResponse().getStatus());
        }

        List<Integer> statuses = inParallel(calls);

        assertThat(statuses).allMatch(s -> s == 200 || s == 409);
        long issued = jdbc.queryForObject("SELECT COUNT(*) FROM vouchers WHERE campaign_id = ?", Long.class, campaign);
        Integer left = jdbc.queryForObject("SELECT vouchers_left FROM campaigns WHERE id = ?", Integer.class, campaign);
        assertThat(issued).isEqualTo(statuses.stream().filter(s -> s == 200).count()).isLessThanOrEqualTo(2);
        assertThat(issued + left).isEqualTo(2);
    }

    @Test
    void twoTillsCannotUseTheSameVoucher() throws Exception {
        long company = company();
        long viewer = viewer(0);
        long campaign = approvedVoucherCampaign(company, 1);
        String code = JsonPath.read(answer(viewer, campaign).andReturn().getResponse().getContentAsString(),
                "$.voucher.code");

        List<Integer> statuses = inParallel(List.of(() -> use(company, code), () -> use(company, code),
                () -> use(company, code)));

        assertThat(statuses).containsOnlyOnce(200);
        assertThat(statuses).filteredOn(s -> s != 200).allMatch(s -> s == 409);
    }

    @Test
    void anExpiredOfferLeavesTheFeedCannotBeAnsweredAndItsVouchersCannotBeUsed() throws Exception {
        long company = company();
        long holder = viewer(0);
        long late = viewer(0);
        long campaign = approvedVoucherCampaign(company, 5);
        String code = JsonPath.read(answer(holder, campaign).andReturn().getResponse().getContentAsString(),
                "$.voucher.code");
        jdbc.update("UPDATE campaigns SET voucher_valid_until = ? WHERE id = ?", today().minusDays(1), campaign);

        mvc.perform(get("/viewer/feed").header("Authorization", bearer(late)))
                .andExpect(jsonPath("$[?(@.id == " + campaign + ")]").isEmpty());
        answer(late, campaign).andExpect(status().isNotFound());
        assertThat(use(company, code)).isEqualTo(409);
        mvc.perform(get("/viewer/vouchers").header("Authorization", bearer(holder)))
                .andExpect(jsonPath("$[0].status").value("EXPIRED"));
    }

    @Test
    void theDatabaseItselfRefusesAHalfDescribedOfferAndAFreeMoneyCampaign() {
        long campaign = activeCampaign(company());

        assertThatThrownBy(() -> jdbc.update("UPDATE campaigns SET reward_kind = 'MONEY_AND_VOUCHER' WHERE id = ?",
                campaign)).isInstanceOf(DataIntegrityViolationException.class);
        assertThatThrownBy(() -> jdbc.update("UPDATE campaigns SET reward_per_user = 0 WHERE id = ?", campaign))
                .isInstanceOf(DataIntegrityViolationException.class);
    }

    private static List<Integer> inParallel(List<Callable<Integer>> calls) throws Exception {
        ExecutorService pool = Executors.newFixedThreadPool(calls.size());
        try {
            List<Integer> out = new ArrayList<>();
            for (Future<Integer> f : pool.invokeAll(calls)) {
                out.add(f.get());
            }
            return out;
        } finally {
            pool.shutdownNow();
        }
    }
}
