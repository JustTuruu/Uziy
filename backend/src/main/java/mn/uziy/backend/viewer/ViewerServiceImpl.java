package mn.uziy.backend.viewer;

import java.time.Clock;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import mn.uziy.backend.auth.Me;
import mn.uziy.backend.auth.MeMapper;
import mn.uziy.backend.common.MarketCalendar;
import mn.uziy.backend.common.Messages;
import mn.uziy.backend.common.NotFoundException;
import mn.uziy.backend.domain.CampaignEntity;
import mn.uziy.backend.domain.CampaignRepository;
import mn.uziy.backend.domain.CampaignStatus;
import mn.uziy.backend.domain.SurveyQuestionRepository;
import mn.uziy.backend.domain.TargetGender;
import mn.uziy.backend.domain.UserEntity;
import mn.uziy.backend.domain.UserRepository;
import mn.uziy.backend.domain.ViewHistoryEntity;
import mn.uziy.backend.domain.ViewHistoryRepository;
import mn.uziy.backend.rejoin.PriorCompletions;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;

@Service
public class ViewerServiceImpl implements ViewerService {

    private final UserRepository users;
    private final CampaignRepository campaigns;
    private final SurveyQuestionRepository questions;
    private final ViewHistoryRepository views;

    private final MeMapper meMapper;
    private final FeedItemMapper feedMapper;
    private final QuestionMapper questionMapper;
    private final ViewHistoryMapper historyMapper;
    private final PriorCompletions priorCompletions;
    private final Clock clock;

    public ViewerServiceImpl(UserRepository users, CampaignRepository campaigns,
                             SurveyQuestionRepository questions, ViewHistoryRepository views,
                             MeMapper meMapper, FeedItemMapper feedMapper,
                             QuestionMapper questionMapper, ViewHistoryMapper historyMapper,
                             PriorCompletions priorCompletions, Clock clock) {
        this.clock = clock;
        this.priorCompletions = priorCompletions;
        this.views = views;
        this.historyMapper = historyMapper;
        this.meMapper = meMapper;
        this.feedMapper = feedMapper;
        this.questionMapper = questionMapper;
        this.users = users;
        this.campaigns = campaigns;
        this.questions = questions;
    }

    @Override
    public Me me(long userId) {
        return meMapper.toMe(users.findById(userId).orElseThrow(() -> new NotFoundException(Messages.USER_NOT_FOUND)));
    }

    @Override
    public List<FeedItemDto> feed(long userId) {
        UserEntity user = users.findById(userId).orElseThrow(() -> new NotFoundException(Messages.USER_NOT_FOUND));
        if (user.getGender() == null || user.getAge() == null || user.getCity() == null) {
            return List.of();
        }

        List<CampaignEntity> list = campaigns.findFeedFor(
                user.getId(),
                TargetGender.valueOf(user.getGender().name()),
                user.getAge(),
                user.getCity(),
                MarketCalendar.today(clock));
        // Campaigns earned under a deleted account of the same number are done for this one too.
        Set<Long> inherited = priorCompletions.inheritedCampaignIds(user.getId());
        if (!inherited.isEmpty()) {
            list = list.stream().filter(c -> !inherited.contains(c.getId())).toList();
        }
        List<Long> companyIds = list.stream().map(CampaignEntity::getCompanyId).distinct().toList();
        Map<Long, String> companyNames = new HashMap<>();
        for (UserEntity company : users.findAllById(companyIds)) {
            companyNames.put(company.getId(), company.getCompanyName() != null ? company.getCompanyName() : "");
        }
        return list.stream()
                .map(c -> feedMapper.toDto(c, companyNames.getOrDefault(c.getCompanyId(), "")))
                .toList();
    }

    @Override
    public List<QuestionDto> questions(long campaignId) {
        // Only a running campaign's survey is public to viewers; a pending or finished one is as good as absent.
        campaigns.findById(campaignId)
                .filter(c -> c.getStatus() == CampaignStatus.ACTIVE)
                .orElseThrow(() -> new NotFoundException(Messages.OFFER_NOT_FOUND));
        return questions.findAllByCampaignIdOrderByPosition(campaignId).stream()
                .map(questionMapper::toDto)
                .toList();
    }

    @Override
    public List<ViewHistoryItemDto> history(long userId) {
        List<ViewHistoryEntity> rows =
                views.findByUserIdOrderByWatchedAtDesc(userId, PageRequest.ofSize(HISTORY_LIMIT));
        Map<Long, CampaignEntity> campaignsById = new HashMap<>();
        for (CampaignEntity c : campaigns.findAllById(rows.stream().map(ViewHistoryEntity::getCampaignId).distinct().toList())) {
            campaignsById.put(c.getId(), c);
        }
        Map<Long, String> companyNames = new HashMap<>();
        List<Long> companyIds = campaignsById.values().stream().map(CampaignEntity::getCompanyId).distinct().toList();
        for (UserEntity company : users.findAllById(companyIds)) {
            companyNames.put(company.getId(), company.getCompanyName() != null ? company.getCompanyName() : "");
        }
        return rows.stream()
                .filter(v -> campaignsById.containsKey(v.getCampaignId()))
                .map(v -> {
                    CampaignEntity c = campaignsById.get(v.getCampaignId());
                    return historyMapper.toDto(v, c, companyNames.getOrDefault(c.getCompanyId(), ""));
                })
                .toList();
    }
}
