package mn.uziy.backend.domain;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

/**
 * Campaigns, including the feed query (spec §4B) and the conditional UPDATEs that make
 * budget decrement and status transitions race-safe.
 */
@Repository
public interface CampaignRepository extends JpaRepository<CampaignEntity, Long> {

    /** Cover edits must not overwrite concurrently changing budgets or moderation state. */
    @Modifying
    @Query("UPDATE CampaignEntity c SET c.thumbnailUrl = :url WHERE c.id = :id")
    int updateThumbnail(@Param("id") long id, @Param("url") @org.jspecify.annotations.Nullable String url);

    List<CampaignEntity> findAllByCompanyIdOrderByCreatedAtDesc(long companyId);

    List<CampaignEntity> findAllByStatusOrderByCreatedAtDesc(CampaignStatus status);

    /**
     * Home-feed query — spec §4B.
     * Returns ACTIVE campaigns that (a) match the viewer's demographics,
     * (b) still have budget (and a voucher that can still be used, when they give one) for at
     * least one more view, (c) haven't already been shown to this user.
     */
    @Query("""
        SELECT c FROM CampaignEntity c
        WHERE c.status = mn.uziy.backend.domain.CampaignStatus.ACTIVE
          AND (c.targetGender = mn.uziy.backend.domain.TargetGender.ALL OR c.targetGender = :userGender)
          AND (:userAge BETWEEN c.minAge AND c.maxAge)
          AND (c.targetCity = 'ALL' OR c.targetCity = :userCity)
          AND c.remainingBudget >= c.costPerView
          AND (c.vouchersLeft IS NULL OR c.vouchersLeft > 0)
          AND (c.voucherValidUntil IS NULL OR c.voucherValidUntil >= :today)
          AND c.id NOT IN (
              SELECT v.campaignId FROM ViewHistoryEntity v WHERE v.userId = :userId
          )
        ORDER BY c.createdAt DESC
    """)
    List<CampaignEntity> findFeedFor(
            @Param("userId") long userId,
            @Param("userGender") TargetGender userGender,
            @Param("userAge") int userAge,
            @Param("userCity") String userCity,
            @Param("today") LocalDate today);

    /**
     * Newest ACTIVE campaigns that still have budget for one more view, with no
     * demographic filter — the sample a not-signed-in visitor sees.
     */
    @Query("""
        SELECT c FROM CampaignEntity c
        WHERE c.status = mn.uziy.backend.domain.CampaignStatus.ACTIVE
          AND c.remainingBudget >= c.costPerView
          AND (c.vouchersLeft IS NULL OR c.vouchersLeft > 0)
          AND (c.voucherValidUntil IS NULL OR c.voucherValidUntil >= :today)
        ORDER BY c.createdAt DESC
    """)
    List<CampaignEntity> findPayableNewestFirst(@Param("today") LocalDate today, Pageable limit);

    /**
     * Atomic budget decrement — decrements iff the campaign still has enough
     * budget AND is ACTIVE. A campaign that gives vouchers counts one down in the same
     * statement (null stays null), so a voucher-only campaign cannot over-issue either. Returns 1 if applied, 0 if not.
     * Used inside the reward transaction (spec §4C) so we can detect races.
     */
    @Modifying
    @Query("""
        UPDATE CampaignEntity c
           SET c.remainingBudget = c.remainingBudget - c.costPerView,
               c.vouchersLeft    = c.vouchersLeft - 1,
               c.updatedAt       = CURRENT_TIMESTAMP
         WHERE c.id = :campaignId
           AND c.status = mn.uziy.backend.domain.CampaignStatus.ACTIVE
           AND c.remainingBudget >= c.costPerView
           AND (c.vouchersLeft IS NULL OR c.vouchersLeft > 0)
    """)
    int tryDecrementBudget(@Param("campaignId") long campaignId);

    /**
     * Company-driven status change (pause / resume / complete), applied only
     * if the row is still in {@code from}. Touches status + updated_at ONLY — a
     * full-entity save here would write back a stale remaining_budget while
     * viewers are concurrently being rewarded (tryDecrementBudget), silently
     * refunding views. Returns 1 if applied, 0 if the status moved meanwhile.
     */
    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("""
        UPDATE CampaignEntity c
           SET c.status    = :to,
               c.updatedAt = :now
         WHERE c.id = :campaignId
           AND c.status = :from
    """)
    int tryTransition(
            @Param("campaignId") long campaignId,
            @Param("from") CampaignStatus from,
            @Param("to") CampaignStatus to,
            @Param("now") OffsetDateTime now);
}
