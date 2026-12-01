package com.derpygecko.lifebuddy.guide;

import com.derpygecko.lifebuddy.ai.dto.ActiveJourney;
import com.derpygecko.lifebuddy.ai.dto.ActiveQuest;
import com.derpygecko.lifebuddy.ai.dto.AiProcessResponse;
import com.derpygecko.lifebuddy.guide.dto.AppliedChanges;

import java.util.List;

/**
 * What the guide chat needs from the quest/journey side of the app.
 * The quest module implements this; the guide only talks to this interface.
 */
public interface QuestGateway {

    /** The user's active quests, sent to the AI so it can say which ones were completed. */
    List<ActiveQuest> activeQuests(Long userId);

    /** The user's active journeys, sent to the AI so it can add quests to one of them. */
    List<ActiveJourney> activeJourneys(Long userId);

    /** Tile types the AI may choose from when it starts a new journey. */
    List<String> availableTileTypes();

    /**
     * Saves what the AI decided in one chat turn (completed quests, new quests, new journey)
     * in a single transaction. Must ignore ids that do not belong to the user.
     */
    AppliedChanges applyAiResult(Long userId, AiProcessResponse aiResult);
}