package com.derpygecko.lifebuddy.guide;

import com.derpygecko.lifebuddy.ai.AiClientService;
import com.derpygecko.lifebuddy.ai.AiServiceException;
import com.derpygecko.lifebuddy.ai.dto.ActiveJourney;
import com.derpygecko.lifebuddy.ai.dto.AiProcessRequest;
import com.derpygecko.lifebuddy.ai.dto.AiProcessResponse;
import com.derpygecko.lifebuddy.ai.dto.JevCheckRequest;
import com.derpygecko.lifebuddy.ai.dto.JevCheckResponse;
import com.derpygecko.lifebuddy.ai.dto.UserContext;
import com.derpygecko.lifebuddy.guide.dto.AppliedChanges;
import com.derpygecko.lifebuddy.guide.dto.InteractionResponse;
import com.derpygecko.lifebuddy.user.PreferenceType;
import com.derpygecko.lifebuddy.user.UserPreference;
import com.derpygecko.lifebuddy.user.UserService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class GuideService {

    static final String FALLBACK_MESSAGE =
            "Your guide is resting right now. Try again in a moment!";
    static final String NOT_RELEVANT_MESSAGE =
            "I can only help with your goals. Tell me what you worked on or what you want to achieve!";

    private static final Logger log = LoggerFactory.getLogger(GuideService.class);

    private final AiClientService aiClientService;
    private final UserService userService;
    private final QuestGateway questGateway;
    private final ChatHistoryService chatHistory;
    private final boolean mockMode;

    public GuideService(AiClientService aiClientService,
                        UserService userService,
                        QuestGateway questGateway,
                        ChatHistoryService chatHistory,
                        @Value("${ai.mock:false}") boolean mockMode) {
        this.aiClientService = aiClientService;
        this.userService = userService;
        this.questGateway = questGateway;
        this.chatHistory = chatHistory;
        this.mockMode = mockMode;
    }

    public InteractionResponse interact(Long userId, String userText) {
        InteractionResponse response = reply(userId, userText);
        chatHistory.record(userId, userText, response.guideMessage());
        return response;
    }

    private InteractionResponse reply(Long userId, String userText) {
        if (mockMode) {
            return InteractionResponse.messageOnly("(mock) Great, I heard: \"" + userText + "\". Keep going!");
        }

        // The AI calls run outside any transaction, so no DB connection is held while waiting for them.
        AiProcessResponse result;
        try {
            List<ActiveJourney> journeys = questGateway.activeJourneys(userId);

            JevCheckResponse check = aiClientService.checkInputWithJev(new JevCheckRequest(
                    userText,
                    journeys.stream().map(ActiveJourney::title).toList()));
            if (!check.isSafe() || !check.isRelevant()) {
                return InteractionResponse.messageOnly(NOT_RELEVANT_MESSAGE);
            }

            result = aiClientService.processTurn(new AiProcessRequest(
                    userText,
                    check.intent(),
                    loadUserContext(userId),
                    questGateway.activeQuests(userId),
                    questGateway.availableTileTypes(),
                    journeys));
        } catch (AiServiceException e) {
            log.warn("AI service unavailable, returning fallback reply", e);
            return InteractionResponse.messageOnly(FALLBACK_MESSAGE);
        }

        AppliedChanges changes = questGateway.applyAiResult(userId, result);

        return new InteractionResponse(
                result.guideReply() != null ? result.guideReply() : FALLBACK_MESSAGE,
                changes.updatedQuests(),
                changes.newMapTile());
    }

    private UserContext loadUserContext(Long userId) {
        List<UserPreference> preferences = userService.getUserPreferencesByUserId(userId);
        return new UserContext(
                valuesOf(preferences, PreferenceType.LIKE),
                valuesOf(preferences, PreferenceType.DISLIKE),
                List.of());
    }

    private static List<String> valuesOf(List<UserPreference> preferences, PreferenceType type) {
        return preferences.stream()
                .filter(p -> p.getPreferenceType() == type)
                .map(UserPreference::getValue)
                .toList();
    }
}