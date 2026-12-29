package mn.uziy.backend.integration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;

/** V24 drops the in-app payment step: unpaid campaigns join the moderation queue, nothing else changes. */
@Testcontainers
class V24MigrationIntegrationTest {

    private static final long UNPAID = 900L;
    private static final long RUNNING = 901L;

    @Container
    static final PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:16-alpine")
            .withDatabaseName("uziy_v24_test")
            .withUsername("test")
            .withPassword("test");

    private static JdbcTemplate jdbc;

    private static void migrateTo(String version) {
        Flyway.configure()
                .dataSource(postgres.getJdbcUrl(), postgres.getUsername(), postgres.getPassword())
                .locations("classpath:db/migration")
                .target(version)
                .load()
                .migrate();
    }

    private static void insertCampaign(long id, String status) {
        jdbc.update("""
                INSERT INTO campaigns (id, company_id, title, duration_seconds, total_budget, remaining_budget,
                                       cost_per_view, reward_per_user, status)
                VALUES (?, 2, 'V24', 30, 1000, 1000, 1000, 700, ?)""", id, status);
    }

    private static String statusOf(long id) {
        return jdbc.queryForObject("SELECT status FROM campaigns WHERE id = ?", String.class, id);
    }

    @BeforeAll
    static void migrate() {
        jdbc = new JdbcTemplate(new DriverManagerDataSource(
                postgres.getJdbcUrl(), postgres.getUsername(), postgres.getPassword()));
        migrateTo("23");
        insertCampaign(UNPAID, "AWAITING_PAYMENT");
        insertCampaign(RUNNING, "ACTIVE");
        jdbc.update("""
                INSERT INTO campaign_payments (campaign_id, company_id, amount, provider, status, reference)
                VALUES (?, 2, 1000, 'SIMULATED', 'PAID', 'UZ-V24')""", RUNNING);
        migrateTo("24");
    }

    @Test
    void anUnpaidCampaignJoinsTheModerationQueueAndOthersKeepTheirStatus() {
        assertThat(statusOf(UNPAID)).isEqualTo("PENDING");
        assertThat(statusOf(RUNNING)).isEqualTo("ACTIVE");
    }

    @Test
    void theOldStatusIsRefusedAndANewRowWaitsForModerationByDefault() {
        assertThatThrownBy(() -> jdbc.update("UPDATE campaigns SET status = 'AWAITING_PAYMENT' WHERE id = ?", RUNNING))
                .isInstanceOf(DataIntegrityViolationException.class);
        jdbc.update("""
                INSERT INTO campaigns (id, company_id, title, duration_seconds, total_budget, remaining_budget,
                                       cost_per_view, reward_per_user)
                VALUES (902, 2, 'default', 30, 1000, 1000, 1000, 700)""");
        assertThat(statusOf(902L)).isEqualTo("PENDING");
    }

    @Test
    void pastPaymentRecordsAreKept() {
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM campaign_payments WHERE reference = 'UZ-V24'",
                Long.class)).isEqualTo(1L);
    }
}
