package com.derpygecko.lifebuddy.guildHall.dto;

import java.util.List;

public record GuildHallJourneyDTO(
        Long id,
        String name,
        String emblem,
        String quote,
        int bountyXp,
        String bountyTitle,
        List<GuildHallQuestDTO> quests
) {
}
