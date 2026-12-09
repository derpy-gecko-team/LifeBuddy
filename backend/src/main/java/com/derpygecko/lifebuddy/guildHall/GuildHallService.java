package com.derpygecko.lifebuddy.guildHall;

import com.derpygecko.lifebuddy.guildHall.dto.GuildHallDTO;
import com.derpygecko.lifebuddy.guildHall.dto.GuildHallJourneyDTO;
import com.derpygecko.lifebuddy.guildHall.dto.GuildHallQuestDTO;
import com.derpygecko.lifebuddy.guildHall.dto.GuildHallTrialDTO;
import com.derpygecko.lifebuddy.guildHall.dto.HeroProgressDTO;
import com.derpygecko.lifebuddy.map.Journey;
import com.derpygecko.lifebuddy.map.JourneyRepository;
import com.derpygecko.lifebuddy.map.Quest;
import com.derpygecko.lifebuddy.map.QuestRepository;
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

@Service
@Transactional(readOnly = true)
public class GuildHallService {
    private static final String FULFILLED = "FULFILLED";
    private static final ZoneId GUILD_HALL_ZONE = ZoneId.of("Europe/Bucharest");

    private final UserService userService;
    private final JourneyRepository journeyRepository;
    private final QuestRepository questRepository;

    public GuildHallService(
            UserService userService,
            JourneyRepository journeyRepository,
            QuestRepository questRepository
    ) {
        this.userService = userService;
        this.journeyRepository = journeyRepository;
        this.questRepository = questRepository;
    }

    public GuildHallDTO getGuildHallData(Long userId) {
        User user = userService.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "User not found"));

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
                && !FULFILLED.equalsIgnoreCase(prerequisite.getStatus())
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
                quest.getStatus().toLowerCase(Locale.ROOT),
                trials,
                quest.getDeadline(),
                quest.isBoss(),
                null,
                sealedReason,
                prerequisite == null ? null : prerequisite.getId()
        );
    }
}
