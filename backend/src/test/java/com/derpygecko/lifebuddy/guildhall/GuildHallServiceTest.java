package com.derpygecko.lifebuddy.guildhall;

import com.derpygecko.lifebuddy.guildhall.dto.GuildHallDTO;
import com.derpygecko.lifebuddy.map.Journey;
import com.derpygecko.lifebuddy.map.JourneyRepository;
import com.derpygecko.lifebuddy.map.Quest;
import com.derpygecko.lifebuddy.map.QuestRepository;
import com.derpygecko.lifebuddy.map.QuestStatus;
import com.derpygecko.lifebuddy.map.QuestTrial;
import com.derpygecko.lifebuddy.map.QuestCompletionService;
import com.derpygecko.lifebuddy.user.User;
import com.derpygecko.lifebuddy.user.UserService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class GuildHallServiceTest {
    private final UserService userService = mock(UserService.class);
    private final JourneyRepository journeyRepository = mock(JourneyRepository.class);
    private final QuestRepository questRepository = mock(QuestRepository.class);
    private final QuestCompletionService questCompletionService =
            new QuestCompletionService(questRepository, userService);
    private final GuildHallService service =
            new GuildHallService(userService, journeyRepository, questRepository, questCompletionService);

    private final User hero = new User();

    @BeforeEach
    void stubHero() {
        when(userService.findById(1L)).thenReturn(Optional.of(hero));
    }

    private Quest questWithStatus(long id, QuestStatus status) {
        Journey journey = new Journey();
        journey.setId(2L);
        Quest quest = new Quest();
        quest.setId(id);
        quest.setTitle("Quest " + id);
        quest.setStatus(status);
        quest.setJourney(journey);
        journey.setQuests(new ArrayList<>(List.of(quest)));
        when(questRepository.findByIdAndJourneyUserId(id, 1L)).thenReturn(Optional.of(quest));
        return quest;
    }

    @Test
    void returnsHeroProgressAndEmptyJourneys() {
        User user = new User();
        when(userService.findById(1L)).thenReturn(Optional.of(user));
        when(journeyRepository.findByUserId(1L)).thenReturn(List.of());
        when(questRepository.countByJourneyUserIdAndStartedAtAfter(eq(1L), any(Instant.class)))
                .thenReturn(0L);

        GuildHallDTO result = service.getGuildHallData(1L);

        assertThat(result.hero().rankTitle()).isEqualTo("Novice");
        assertThat(result.hero().level()).isEqualTo(1);
        assertThat(result.hero().xp()).isZero();
        assertThat(result.hero().xpToNext()).isEqualTo(100);
        assertThat(result.journeys()).isEmpty();
        assertThat(result.newToday()).isZero();
    }

    @Test
    void mapsNestedQuestTrialsAndPrerequisiteReason() {
        User user = new User();
        when(userService.findById(1L)).thenReturn(Optional.of(user));

        Journey journey = new Journey();
        journey.setId(2L);
        journey.setTitle("Get fit");
        journey.setEmblem("emblem_gym.png");
        journey.setQuote("One step at a time");
        journey.setBountyXp(100);

        Quest prerequisite = new Quest();
        prerequisite.setId(3L);
        prerequisite.setTitle("Pack your bag");
        prerequisite.setStatus(QuestStatus.OPEN);

        Quest quest = new Quest();
        quest.setId(4L);
        quest.setJourney(journey);
        quest.setTitle("Go to the gym");
        quest.setStatus(QuestStatus.SEALED);
        quest.setPrerequisite(prerequisite);

        QuestTrial trial = new QuestTrial();
        trial.setId(5L);
        trial.setTitle("Pack the bag");
        quest.setTrials(List.of(trial));
        journey.setQuests(List.of(quest));

        when(journeyRepository.findByUserId(1L)).thenReturn(List.of(journey));
        when(questRepository.countByJourneyUserIdAndStartedAtAfter(eq(1L), any(Instant.class)))
                .thenReturn(1L);

        GuildHallDTO result = service.getGuildHallData(1L);

        assertThat(result.newToday()).isEqualTo(1);
        assertThat(result.journeys()).hasSize(1);
        assertThat(result.journeys().get(0).emblem()).isEqualTo("emblem_gym.png");
        assertThat(result.journeys().get(0).quests()).hasSize(1);
        assertThat(result.journeys().get(0).quests().get(0).status()).isEqualTo("sealed");
        assertThat(result.journeys().get(0).quests().get(0).sealedReason())
                .isEqualTo("Finish \"Pack your bag\" first");
        assertThat(result.journeys().get(0).quests().get(0).trials())
                .singleElement()
                .satisfies(mappedTrial -> {
                    assertThat(mappedTrial.id()).isEqualTo(5L);
                    assertThat(mappedTrial.title()).isEqualTo("Pack the bag");
                    assertThat(mappedTrial.done()).isFalse();
                });
    }

    @Test
    void swearOathTurnsAnOpenQuestIntoSworn() {
        Quest quest = questWithStatus(4L, QuestStatus.OPEN);

        service.swearOath(1L, 4L);

        assertThat(quest.getStatus()).isEqualTo(QuestStatus.SWORN);
    }

    @Test
    void swearOathRejectsAQuestThatIsNotOpen() {
        questWithStatus(4L, QuestStatus.SWORN);

        assertThatThrownBy(() -> service.swearOath(1L, 4L))
                .hasMessageContaining("Only open quests can be sworn.");
    }

    @Test
    void abandonOathCostsXpButNeverBelowZero() {
        hero.setXp(5);
        Quest quest = questWithStatus(4L, QuestStatus.SWORN);

        service.abandonOath(1L, 4L);

        assertThat(quest.getStatus()).isEqualTo(QuestStatus.OPEN);
        assertThat(hero.getXp()).isZero();
    }

    @Test
    void trialsNeedASwornQuest() {
        questWithStatus(4L, QuestStatus.OPEN);

        assertThatThrownBy(() -> service.setTrialDone(1L, 4L, 5L, true))
                .hasMessageContaining("Swear the oath before attempting its trials.");
    }

    @Test
    void claimNeedsEveryTrialDone() {
        Quest quest = questWithStatus(4L, QuestStatus.SWORN);
        QuestTrial trial = new QuestTrial();
        trial.setId(5L);
        quest.setTrials(List.of(trial));

        assertThatThrownBy(() -> service.claimBounty(1L, 4L))
                .hasMessageContaining("Finish every trial before completing the quest.");
    }

    @Test
    void claimFulfilsTheQuestPaysXpAndJourneyBountyAndUnsealsDependents() {
        Quest quest = questWithStatus(4L, QuestStatus.SWORN);
        quest.setXp(40);
        quest.getJourney().setBountyXp(100);
        Quest dependent = new Quest();
        dependent.setStatus(QuestStatus.SEALED);
        when(questRepository.findByPrerequisiteIdAndStatus(4L, QuestStatus.SEALED))
                .thenReturn(List.of(dependent));

        service.claimBounty(1L, 4L);

        assertThat(quest.getStatus()).isEqualTo(QuestStatus.FULFILLED);
        assertThat(quest.getCompletedAt()).isNotNull();
        assertThat(dependent.getStatus()).isEqualTo(QuestStatus.OPEN);
        assertThat(hero.getXp()).isEqualTo(140);
    }

    @Test
    void swearOathRejectsAQuestWithAnUnfinishedPrerequisite() {
        Quest quest = questWithStatus(4L, QuestStatus.OPEN);
        Quest prerequisite = new Quest();
        prerequisite.setTitle("Pack your bag");
        prerequisite.setStatus(QuestStatus.OPEN);
        quest.setPrerequisite(prerequisite);

        assertThatThrownBy(() -> service.swearOath(1L, 4L))
                .hasMessageContaining("Finish \"Pack your bag\" first.");
        assertThat(quest.getStatus()).isEqualTo(QuestStatus.OPEN);
    }
}