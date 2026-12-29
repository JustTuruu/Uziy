package mn.uziy.backend.company;

import static mn.uziy.backend.common.FieldMessages.*;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.List;
import mn.uziy.backend.domain.RewardKind;
import mn.uziy.backend.domain.TargetGender;
import org.jspecify.annotations.Nullable;

/**
 * Pricing inputs: {@code totalBudget} plus EXACTLY ONE of {@code targetViewers} (VIEWERS
 * mode) or {@code rewardPerUser} (REWARD mode). The server derives everything else
 * with the current platform commission — cost-per-view is never taken from
 * the client (an unknown {@code costPerView} field in the JSON is ignored).
 *
 * <p>Missing JSON fields get the same defaults the Kotlin data class had (see the compact
 * constructor); the component types are boxed so "absent" can be told apart from zero.
 *
 * @param hasVideo      set false for survey-only campaigns (videoUrl + durationSeconds ignored)
 * @param totalBudget   B, whole ₮. Nullable so a missing value gets the Mongolian pricing message
 * @param rewardPerUser R, whole ₮
 * @param rewardKind    MONEY when absent. VOUCHER carries no money: only {@code targetViewers} (= vouchers) is sent
 * @param voucher       the offer; required exactly when the kind gives a voucher ({@link VoucherOfferRule})
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record CreateCampaignReq(
        @NotBlank(message = TITLE_REQUIRED) @Size(max = MAX_TITLE, message = TITLE_TOO_LONG) String title,
        @Size(max = MAX_VIDEO_URL, message = VIDEO_URL_TOO_LONG) String videoUrl,
        Boolean hasVideo,
        Integer durationSeconds,
        TargetGender targetGender,
        Integer minAge,
        Integer maxAge,
        @Size(max = MAX_CITY, message = CITY_TOO_LONG) String targetCity,
        @Nullable Double totalBudget,
        @Nullable Integer targetViewers,
        @Nullable Double rewardPerUser,
        @Size(max = MAX_QUESTIONS, message = TOO_MANY_QUESTIONS) @Valid List<NewQuestion> questions,
        RewardKind rewardKind,
        @Nullable @Valid NewVoucher voucher) {

    // These mirror the column sizes (and sane survey sizes), so an over-long value is a clear 400 and not a
    // database error.
    public static final int MAX_TITLE = 200;
    public static final int MAX_VIDEO_URL = 500;
    public static final int MAX_CITY = 50;
    public static final int MAX_QUESTIONS = 20;
    public static final int MAX_PROMPT = 1_000;
    public static final int MAX_OPTIONS = 20;
    public static final int MAX_OPTION_LENGTH = 200;
    public static final int MAX_VOUCHER_TITLE = 80;
    public static final int MAX_VOUCHER_TERMS = 300;

    public CreateCampaignReq {
        videoUrl = videoUrl == null ? "" : videoUrl;
        hasVideo = hasVideo == null || hasVideo;
        durationSeconds = durationSeconds == null ? 0 : durationSeconds;
        targetGender = targetGender == null ? TargetGender.ALL : targetGender;
        minAge = minAge == null ? 0 : minAge;
        maxAge = maxAge == null ? 100 : maxAge;
        targetCity = targetCity == null ? "ALL" : targetCity;
        questions = questions == null ? List.of() : List.copyOf(questions);
        rewardKind = rewardKind == null ? RewardKind.MONEY : rewardKind;
    }

    /** A campaign that rewards with money only. */
    public CreateCampaignReq(String title, @Nullable String videoUrl, @Nullable Boolean hasVideo,
                             @Nullable Integer durationSeconds, @Nullable TargetGender targetGender,
                             @Nullable Integer minAge, @Nullable Integer maxAge, @Nullable String targetCity,
                             @Nullable Double totalBudget, @Nullable Integer targetViewers,
                             @Nullable Double rewardPerUser, @Nullable List<NewQuestion> questions) {
        this(title, videoUrl, hasVideo, durationSeconds, targetGender, minAge, maxAge, targetCity, totalBudget,
                targetViewers, rewardPerUser, questions, RewardKind.MONEY, null);
    }

    /** A request with only the required title and defaults everywhere else. */
    public static CreateCampaignReq of(String title) {
        return new CreateCampaignReq(title, null, null, null, null, null, null, null,
                null, null, null, null);
    }

    /**
     * @param title      what the holder gets ("1 кофе үнэгүй")
     * @param terms      where and how it is used; optional
     * @param validUntil the last day it can be used
     */
    public record NewVoucher(
            @NotBlank(message = VOUCHER_TITLE_REQUIRED) @Size(max = MAX_VOUCHER_TITLE, message = VOUCHER_TITLE_TOO_LONG) String title,
            @Nullable @Size(max = MAX_VOUCHER_TERMS, message = VOUCHER_TERMS_TOO_LONG) String terms,
            @NotNull(message = VOUCHER_DATE_REQUIRED) LocalDate validUntil) {

        public NewVoucher {
            title = title == null ? null : title.strip();
            terms = terms == null || terms.isBlank() ? null : terms.strip();
        }
    }

    /**
     * @param type SINGLE_CHOICE | MULTI_CHOICE | TEXT | RATING (options are ignored: {@link RatingScale})
     *             | QUIZ (needs {@code correctAnswer}: {@link QuizQuestion})
     * @param correctAnswer the option a QUIZ question accepts; ignored for every other type
     */
    public record NewQuestion(
            @NotNull(message = QUESTION_REQUIRED) @Size(max = MAX_PROMPT, message = QUESTION_TOO_LONG) String prompt,
            @NotNull(message = QUESTION_TYPE_REQUIRED) @Size(max = 20, message = QUESTION_TYPE_REQUIRED) String type,
            @Size(max = MAX_OPTIONS, message = TOO_MANY_OPTIONS) List<@Size(max = MAX_OPTION_LENGTH, message = OPTION_TOO_LONG) String> options,
            Boolean required,
            @Nullable @Size(max = MAX_OPTION_LENGTH, message = OPTION_TOO_LONG) String correctAnswer) {

        public NewQuestion {
            options = options == null ? List.of() : List.copyOf(options);
            required = required == null || required;
        }

        public NewQuestion(String prompt, String type, List<String> options, Boolean required) {
            this(prompt, type, options, required, null);
        }

        public NewQuestion(String prompt, String type) {
            this(prompt, type, null, null, null);
        }
    }
}
