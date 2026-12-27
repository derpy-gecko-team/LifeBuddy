package com.derpygecko.lifebuddy.guide;

import com.derpygecko.lifebuddy.ai.AiClientService;
import com.derpygecko.lifebuddy.ai.AiServiceException;
import com.derpygecko.lifebuddy.ai.dto.ActiveJourney;
import com.derpygecko.lifebuddy.ai.dto.ActiveQuest;
import com.derpygecko.lifebuddy.ai.dto.AiProcessRequest;
import com.derpygecko.lifebuddy.ai.dto.AiProcessResponse;
import com.derpygecko.lifebuddy.ai.dto.JevCheckResponse;
import com.derpygecko.lifebuddy.guide.dto.AppliedChanges;
import com.derpygecko.lifebuddy.guide.dto.InteractionResponse;
import com.derpygecko.lifebuddy.guide.dto.MapTileSummary;
import com.derpygecko.lifebuddy.guide.dto.QuestSummary;
import com.derpygecko.lifebuddy.user.UserService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class GuideServiceTest {

    private final AiClientService ai = mock(AiClientService.class);
    private final UserService users = mock(UserService.class);
    private final QuestGateway quests = mock(QuestGateway.class);

    private final ChatHistoryService history = mock(ChatHistoryService.class);

    private GuideService service(boolean mockMode) {
        return new GuideService(ai, users, quests, history, mockMode);
    }

    private void aiAccepts() {
        when(ai.checkInputWithJev(any())).thenReturn(new JevCheckResponse(true, true, "COMPLETE_QUEST", "ok"));
    }

    @Test
    void mockModeNeverCallsAi() {
        assertThat(service(true).interact(1L, "hello").guideMessage()).startsWith("(mock)");
        verifyNoInteractions(ai, quests);
    }

    @Test
    void irrelevantInputIsRejectedPolitely() {
        when(ai.checkInputWithJev(any())).thenReturn(new JevCheckResponse(true, false, "OTHER", "off-topic"));

        assertThat(service(false).interact(1L, "what's the weather").guideMessage())
                .isEqualTo(GuideService.NOT_RELEVANT_MESSAGE);
        verify(quests, never()).applyAiResult(any(), any());
    }

    @Test
    void sendsActiveQuestsAndJourneysToTheAi() {
        aiAccepts();
        when(quests.activeQuests(1L)).thenReturn(List.of(new ActiveQuest(102L, "Go to the gym once")));
        when(quests.activeJourneys(1L)).thenReturn(List.of(new ActiveJourney(7L, "Get fit", "GYM")));
        when(quests.availableTileTypes()).thenReturn(List.of("GYM", "FOREST"));
        when(ai.processTurn(any())).thenReturn(new AiProcessResponse("ok", null, null, null, null, null));
        when(quests.applyAiResult(eq(1L), any())).thenReturn(AppliedChanges.none());

        service(false).interact(1L, "did cardio");

        ArgumentCaptor<AiProcessRequest> sent = ArgumentCaptor.forClass(AiProcessRequest.class);
        verify(ai).processTurn(sent.capture());
        assertThat(sent.getValue().activeQuests()).extracting(ActiveQuest::id).containsExactly(102L);
        assertThat(sent.getValue().activeJourneys()).extracting(ActiveJourney::id).containsExactly(7L);
        assertThat(sent.getValue().availableTileTypes()).containsExactly("GYM", "FOREST");
    }

    @Test
    void returnsWhatTheQuestSideSaved() {
        aiAccepts();
        AiProcessResponse aiResult = new AiProcessResponse("Great job!", null, List.of(102L), "GYM", "Get fit", null);
        when(ai.processTurn(any())).thenReturn(aiResult);
        when(quests.applyAiResult(1L, aiResult)).thenReturn(new AppliedChanges(
                List.of(new QuestSummary(102L, "Go to the gym once", "COMPLETED")),
                new MapTileSummary(7L, "GYM", 1, 0, 0)));

        InteractionResponse response = service(false).interact(1L, "did cardio");

        assertThat(response.guideMessage()).isEqualTo("Great job!");
        assertThat(response.updatedQuests()).extracting(QuestSummary::status).containsExactly("COMPLETED");
        assertThat(response.newMapTile().tileId()).isEqualTo(7L);
    }

    @Test
    void missingGuideReplyFallsBackToFriendlyMessage() {
        aiAccepts();
        when(ai.processTurn(any())).thenReturn(new AiProcessResponse(null, null, null, null, null, null));
        when(quests.applyAiResult(eq(1L), any())).thenReturn(AppliedChanges.none());

        assertThat(service(false).interact(1L, "hi").guideMessage()).isEqualTo(GuideService.FALLBACK_MESSAGE);
    }

    @Test
    void aiFailureGivesFallbackAndSavesNothing() {
        when(ai.checkInputWithJev(any())).thenThrow(new AiServiceException("down", null));

        assertThat(service(false).interact(1L, "hi").guideMessage()).isEqualTo(GuideService.FALLBACK_MESSAGE);
        verify(quests, never()).applyAiResult(any(), any());
    }

    @Test
    void everyExchangeIsSavedToTheHistory() {
        service(true).interact(1L, "hello");

        verify(history).record(eq(1L), eq("hello"), startsWith("(mock)"));
    }
}