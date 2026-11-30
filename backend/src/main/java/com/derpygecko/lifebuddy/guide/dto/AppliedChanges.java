package com.derpygecko.lifebuddy.guide.dto;

import java.util.List;

/** What one chat turn changed: quests created or completed, and the new map tile if a journey was created. */
public record AppliedChanges(List<QuestSummary> updatedQuests, MapTileSummary newMapTile) {

    public AppliedChanges {
        updatedQuests = updatedQuests == null ? List.of() : updatedQuests;
    }

    public static AppliedChanges none() {
        return new AppliedChanges(List.of(), null);
    }
}