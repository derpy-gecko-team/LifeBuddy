package com.derpygecko.lifebuddy.guide;

import com.derpygecko.lifebuddy.ai.dto.ActiveJourney;
import com.derpygecko.lifebuddy.ai.dto.ActiveQuest;
import com.derpygecko.lifebuddy.ai.dto.AiProcessResponse;
import com.derpygecko.lifebuddy.guide.dto.AppliedChanges;
import org.springframework.stereotype.Component;

import java.util.List;

/**
 * Placeholder until the quest module implements {@link QuestGateway}.
 * Delete this class when the real implementation is added.
 */
@Component
public class NoOpQuestGateway implements QuestGateway {

    @Override
    public List<ActiveQuest> activeQuests(Long userId) {
        return List.of();
    }

    @Override
    public List<ActiveJourney> activeJourneys(Long userId) {
        return List.of();
    }

    @Override
    public List<String> availableTileTypes() {
        return List.of();
    }

    @Override
    public AppliedChanges applyAiResult(Long userId, AiProcessResponse aiResult) {
        return AppliedChanges.none();
    }
}