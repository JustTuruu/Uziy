package mn.uziy.backend.domain;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

@Repository
public interface VoucherRepository extends JpaRepository<VoucherEntity, Long> {

    String DETAILS = """
        SELECT new mn.uziy.backend.domain.VoucherDetails(v.code, v.issuedAt, v.usedAt, c.id, c.title,
               c.voucherTitle, c.voucherTerms, c.voucherValidUntil, u.companyName)
          FROM VoucherEntity v
          JOIN CampaignEntity c ON c.id = v.campaignId
          JOIN UserEntity u ON u.id = c.companyId
        """;

    /** 1 when issued, 0 when the code is already taken (the caller draws another one; no transaction is lost). */
    @Modifying
    @Query(nativeQuery = true, value = """
        INSERT INTO vouchers (campaign_id, user_id, code, issued_at)
        VALUES (:campaignId, :userId, :code, :issuedAt)
        ON CONFLICT (code) DO NOTHING
        """)
    int tryIssue(@Param("campaignId") long campaignId, @Param("userId") long userId,
                 @Param("code") String code, @Param("issuedAt") OffsetDateTime issuedAt);

    /** 1 when this call used the voucher; 0 when it is unknown to the company, used already or expired. */
    @Modifying
    @Query(nativeQuery = true, value = """
        UPDATE vouchers v
           SET used_at = :now
          FROM campaigns c
         WHERE c.id = v.campaign_id
           AND c.company_id = :companyId
           AND v.code = :code
           AND v.used_at IS NULL
           AND c.voucher_valid_until >= :today
        """)
    int tryUse(@Param("companyId") long companyId, @Param("code") String code,
               @Param("now") OffsetDateTime now, @Param("today") LocalDate today);

    @Query(DETAILS + " WHERE v.userId = :userId ORDER BY v.issuedAt DESC, v.id DESC")
    List<VoucherDetails> findAllOfViewer(@Param("userId") long userId);

    @Query(DETAILS + " WHERE v.code = :code AND c.companyId = :companyId")
    Optional<VoucherDetails> findOfCompany(@Param("companyId") long companyId, @Param("code") String code);

    long countByCampaignId(long campaignId);

    long countByCampaignIdAndUsedAtIsNotNull(long campaignId);
}
