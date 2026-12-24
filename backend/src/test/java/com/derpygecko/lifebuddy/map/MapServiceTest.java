package com.derpygecko.lifebuddy.map;

import com.derpygecko.lifebuddy.ai.dto.AiProcessResponse;
import com.derpygecko.lifebuddy.ai.dto.QuestToCreate;
import com.derpygecko.lifebuddy.guide.dto.AppliedChanges;
import com.derpygecko.lifebuddy.guide.dto.QuestSummary;
import com.derpygecko.lifebuddy.user.User;
import com.derpygecko.lifebuddy.user.UserRepository;
import com.derpygecko.lifebuddy.user.UserService;
import com.derpygecko.lifebuddy.map.QuestCompletionService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class MapServiceTest {

    private final JourneyRepository journeys = mock(JourneyRepository.class);
    private final QuestRepository quests = mock(QuestRepository.class);
    private final UserRepository users = mock(UserRepository.class);
    private final UserService userService = mock(UserService.class);
    private final User hero = new User();
    private final QuestCompletionService questCompletionService =
            new QuestCompletionService(quests, userService);
    private final MapService service = new MapService(journeys, quests, users, questCompletionService);

    @BeforeEach
    void setUp() {
        when(users.findById(1L)).thenReturn(Optional.of(hero));
        when(userService.findById(1L)).thenReturn(Optional.of(hero));
        when(journeys.save(any())).thenAnswer(invocation -> invocation.getArgument(0));
        when(quests.save(any())).thenAnswer(invocation -> invocation.getArgument(0));
    }

    private static Quest activeQuest(long id) {
        Quest quest = new Quest();
        quest.setId(id);
        quest.setTitle("Quest " + id);
        return quest;
    }

    @Test
    void completesOnlyTheUsersOwnQuests() {
        Quest own = activeQuest(5L);
        own.setStatus(QuestStatus.SWORN);
        own.setXp(40);
        Journey journey = new Journey();
        journey.setBountyXp(100);
        journey.setQuests(List.of(own));
        own.setJourney(journey);
        Quest dependent = activeQuest(6L);
        dependent.setStatus(QuestStatus.SEALED);
        when(quests.findByIdAndJourneyUserId(5L, 1L)).thenReturn(Optional.of(own));
        when(quests.findByIdAndJourneyUserId(99L, 1L)).thenReturn(Optional.empty());
        when(quests.findByPrerequisiteIdAndStatus(5L, QuestStatus.SEALED))
                .thenReturn(List.of(dependent));

        AppliedChanges changes = service.applyAiResult(1L,
                new AiProcessResponse("ok", null, List.of(5L, 99L), null, null, null));

        assertThat(own.getStatus()).isEqualTo(QuestStatus.FULFILLED);
        assertThat(dependent.getStatus()).isEqualTo(QuestStatus.OPEN);
        assertThat(hero.getXp()).isEqualTo(140);
        assertThat(changes.updatedQuests()).extracting(QuestSummary::id).containsExactly(5L);
    }

    @Test
    void chatCompletionRequiresEveryTrialToBeDone() {
        Quest quest = activeQuest(5L);
        quest.setStatus(QuestStatus.SWORN);
        QuestTrial trial = new QuestTrial();
        quest.setTrials(List.of(trial));
        when(quests.findByIdAndJourneyUserId(5L, 1L)).thenReturn(Optional.of(quest));

        assertThatThrownBy(() -> service.applyAiResult(1L,
                new AiProcessResponse("ok", null, List.of(5L), null, null, null)))
                .isInstanceOf(ResponseStatusException.class)
                .hasMessageContaining("Finish every trial");
        assertThat(quest.getStatus()).isEqualTo(QuestStatus.SWORN);
        assertThat(hero.getXp()).isZero();
    }

    @Test
    void activeJourneysIncludesJourneysWithActiveStatus() {
        Journey journey = new Journey();
        journey.setId(3L);
        journey.setTitle("Journey");
        journey.setStatus(MapService.JOURNEY_ACTIVE);
        when(journeys.findByUserId(1L)).thenReturn(List.of(journey));

        assertThat(service.activeJourneys(1L))
                .extracting("id")
                .containsExactly(3L);
    }

    @Test
    void activeQuestsIncludesOpenAndSwornQuests() {
        Quest open = activeQuest(5L);
        Quest sworn = activeQuest(6L);
        sworn.setStatus(QuestStatus.SWORN);
        when(quests.findByJourneyUserIdAndStatusIn(1L, MapService.QUEST_IN_PROGRESS))
                .thenReturn(List.of(open, sworn));

        assertThat(service.activeQuests(1L))
                .extracting("id")
                .containsExactly(5L, 6L);
    }

    @Test
    void ignoresAJourneyThatIsNotTheUsers() {
        when(journeys.findByIdAndUserId(42L, 1L)).thenReturn(Optional.empty());

        AppliedChanges changes = service.applyAiResult(1L, new AiProcessResponse(
                "ok", List.of(new QuestToCreate("Run 5 km", "FITNESS")), null, null, null, 42L));

        assertThat(changes.updatedQuests()).isEmpty();
        assertThat(changes.newMapTile()).isNull();
    }

    @Test
    void createsFirstJourneyAtTheCenterWithAKnownTileType() {
        when(journeys.findByUserId(1L)).thenReturn(List.of());

        AppliedChanges changes = service.applyAiResult(1L, new AiProcessResponse(
                "ok", List.of(new QuestToCreate("Run 5 km", "FITNESS")), null, "NOT_A_TILE", "Get fit", null));

        assertThat(changes.newMapTile()).isNotNull();
        assertThat(changes.newMapTile().q()).isZero();
        assertThat(changes.newMapTile().r()).isZero();
        assertThat(changes.newMapTile().tileType()).isEqualTo(MapService.DEFAULT_TILE_TYPE);
        assertThat(changes.updatedQuests()).extracting(QuestSummary::title).containsExactly("Run 5 km");
    }

    @Test
    void journeyOfAnotherUserIsNotFound() {
        when(journeys.findByIdAndUserId(7L, 1L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.getJourneyDetails(1L, 7L))
                .isInstanceOf(ResponseStatusException.class);
    }

    @Test
    void journeyDetailsIncludeQuestTrackingFields() {
        Instant startedAt = Instant.parse("2026-01-01T10:00:00Z");
        Instant completedAt = Instant.parse("2026-01-01T11:30:00Z");

        Journey journey = new Journey();
        journey.setId(7L);
        journey.setTitle("Fitness");
        journey.setTileType("FITNESS");
        journey.setStatus("ACTIVE");

        Quest quest = activeQuest(5L);
        quest.setJourney(journey);
        quest.setCategory("FITNESS");
        quest.setStartedAt(startedAt);
        quest.setCompletedAt(completedAt);
        quest.setStatus(QuestStatus.FULFILLED);
        quest.setBoss(true);
        journey.setQuests(List.of(quest));

        when(journeys.findByIdAndUserId(7L, 1L)).thenReturn(Optional.of(journey));

        MapDtos.JourneyDetailDto result = service.getJourneyDetails(1L, 7L);
        MapDtos.QuestDto mapped = result.completedQuests().get(0);

        assertThat(mapped.category()).isEqualTo("FITNESS");
        assertThat(mapped.startedAt()).isEqualTo(startedAt);
        assertThat(mapped.completedAt()).isEqualTo(completedAt);
        assertThat(mapped.durationMinutes()).isEqualTo(90L);
        assertThat(mapped.isBoss()).isTrue();
    }
}