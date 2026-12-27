package com.derpygecko.lifebuddy.guildhall;

import com.derpygecko.lifebuddy.guildhall.dto.GuildHallDTO;
import com.derpygecko.lifebuddy.guildhall.dto.GuildHallJourneyDTO;
import com.derpygecko.lifebuddy.guildhall.dto.GuildHallQuestDTO;
import com.derpygecko.lifebuddy.guildhall.dto.GuildHallTrialDTO;
import com.derpygecko.lifebuddy.guildhall.dto.HeroProgressDTO;
import com.derpygecko.lifebuddy.map.Journey;
import com.derpygecko.lifebuddy.map.JourneyRepository;
import com.derpygecko.lifebuddy.map.Quest;
import com.derpygecko.lifebuddy.map.QuestRepository;
import com.derpygecko.lifebuddy.map.QuestStatus;
import com.derpygecko.lifebuddy.map.QuestTrial;
import com.derpygecko.lifebuddy.map.QuestCompletionService;
import com.derpygecko.lifebuddy.user.User;
import com.derpygecko.lifebuddy.user.UserService;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Locale;

import static com.derpygecko.lifebuddy.map.QuestStatus.*;

@Service
@Transactional(readOnly = true)
public class GuildHallService {
    static final int ABANDON_COST = 10;
    private static final ZoneId GUILD_HALL_ZONE = ZoneId.of("Europe/Bucharest");

    private final UserService userService;
    private final JourneyRepository journeyRepository;
    private final QuestRepository questRepository;
    private final QuestCompletionService questCompletionService;

    public GuildHallService(
            UserService userService,
            JourneyRepository journeyRepository,
            QuestRepository questRepository,
            QuestCompletionService questCompletionService
    ) {
        this.userService = userService;
        this.journeyRepository = journeyRepository;
        this.questRepository = questRepository;
        this.questCompletionService = questCompletionService;
    }

    public GuildHallDTO getGuildHallData(Long userId) {
        User user = currentUser(userId);

        List<GuildHallJourneyDTO> journeys = journeyRepository.findByUserId(userId).stream()
                .map(this::toJourneyDto)
                .toList();

        Instant startOfToday = LocalDate.now(GUILD_HALL_ZONE)
                .atStartOfDay(GUILD_HALL_ZONE)
                .toInstant();
        long newToday = questRepository.countByJourneyUserIdAndStartedAtAfter(userId, startOfToday);

        HeroProgressDTO hero = HeroProgressCalculator.from(user.getXp(), user.getCoins());
        return new GuildHallDTO(hero, journeys, newToday);
    }

    @Transactional
    public GuildHallDTO swearOath(Long userId, Long questId) {
        Quest quest = ownedQuest(userId, questId);
        requireStatus(quest, OPEN, "Only open quests can be sworn.");
        Quest prerequisite = quest.getPrerequisite();
        if (prerequisite != null && prerequisite.getStatus() != FULFILLED) {
            throw conflict("Finish \"" + prerequisite.getTitle() + "\" first.");
        }
        quest.setStatus(SWORN);
        return getGuildHallData(userId);
    }

    @Transactional
    public GuildHallDTO abandonOath(Long userId, Long questId) {
        Quest quest = ownedQuest(userId, questId);
        requireStatus(quest, SWORN, "Only sworn quests can be abandoned.");
        quest.setStatus(OPEN);

        User user = currentUser(userId);
        user.setXp(Math.max(0, user.getXp() - ABANDON_COST));
        return getGuildHallData(userId);
    }

    @Transactional
    public GuildHallDTO setTrialDone(Long userId, Long questId, Long trialId, boolean done) {
        Quest quest = ownedQuest(userId, questId);
        switch (quest.getStatus()) {
            case SWORN -> { }
            case FULFILLED -> throw conflict("This quest is already fulfilled.");
            case SEALED -> throw conflict("This quest is sealed.");
            default -> throw conflict("Swear the oath before attempting its trials.");
        }

        QuestTrial trial = quest.getTrials().stream()
                .filter(t -> t.getId().equals(trialId))
                .findFirst()
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Trial not found"));
        trial.setDone(done);
        return getGuildHallData(userId);
    }

    @Transactional
    public GuildHallDTO claimBounty(Long userId, Long questId) {
        Quest quest = ownedQuest(userId, questId);
        requireStatus(quest, SWORN, "Only sworn quests can be claimed.");
        questCompletionService.complete(userId, quest);
        return getGuildHallData(userId);
    }

    private User currentUser(Long userId) {
        return userService.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "User not found"));
    }

    private Quest ownedQuest(Long userId, Long questId) {
        return questRepository.findByIdAndJourneyUserId(questId, userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Quest not found"));
    }

    private static void requireStatus(Quest quest, QuestStatus expected, String message) {
        if (quest.getStatus() != expected) {
            throw conflict(message);
        }
    }

    private static ResponseStatusException conflict(String message) {
        return new ResponseStatusException(HttpStatus.CONFLICT, message);
    }

    private GuildHallJourneyDTO toJourneyDto(Journey journey) {
        List<GuildHallQuestDTO> quests = journey.getQuests().stream()
                .map(this::toQuestDto)
                .toList();

        return new GuildHallJourneyDTO(
                journey.getId(),
                journey.getTitle(),
                journey.getEmblem(),
                journey.getQuote(),
                journey.getBountyXp(),
                null,
                quests
        );
    }

    private GuildHallQuestDTO toQuestDto(Quest quest) {
        List<GuildHallTrialDTO> trials = quest.getTrials().stream()
                .map(trial -> new GuildHallTrialDTO(trial.getId(), trial.getTitle(), trial.isDone()))
                .toList();

        Quest prerequisite = quest.getPrerequisite();
        String sealedReason = prerequisite != null
                && prerequisite.getStatus() != FULFILLED
                ? "Finish \"" + prerequisite.getTitle() + "\" first"
                : null;

        return new GuildHallQuestDTO(
                quest.getId(),
                quest.getJourney().getId(),
                quest.getTitle(),
                quest.getFlavor(),
                quest.getDescription(),
                quest.getIcon(),
                quest.getXp(),
                quest.getPeril(),
                quest.getStatus().name().toLowerCase(Locale.ROOT),
                trials,
                quest.getDeadline(),
                quest.isBoss(),
                null,
                sealedReason,
                prerequisite == null ? null : prerequisite.getId()
        );
    }
}