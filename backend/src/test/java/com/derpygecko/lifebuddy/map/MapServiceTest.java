package com.derpygecko.lifebuddy.map;

import com.derpygecko.lifebuddy.ai.dto.AiProcessResponse;
import com.derpygecko.lifebuddy.ai.dto.QuestToCreate;
import com.derpygecko.lifebuddy.guide.dto.AppliedChanges;
import com.derpygecko.lifebuddy.guide.dto.QuestSummary;
import com.derpygecko.lifebuddy.user.User;
import com.derpygecko.lifebuddy.user.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;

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
    private final MapService service = new MapService(journeys, quests, users);

    @BeforeEach
    void setUp() {
        when(users.findById(1L)).thenReturn(Optional.of(new User()));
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
        when(quests.findByIdAndJourneyUserId(5L, 1L)).thenReturn(Optional.of(own));
        when(quests.findByIdAndJourneyUserId(99L, 1L)).thenReturn(Optional.empty());

        AppliedChanges changes = service.applyAiResult(1L,
                new AiProcessResponse("ok", null, List.of(5L, 99L), null, null, null));

        assertThat(own.getStatus()).isEqualTo(MapService.COMPLETED);
        assertThat(changes.updatedQuests()).extracting(QuestSummary::id).containsExactly(5L);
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
}