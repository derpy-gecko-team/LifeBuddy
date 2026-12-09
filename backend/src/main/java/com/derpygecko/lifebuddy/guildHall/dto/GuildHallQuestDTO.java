package com.derpygecko.lifebuddy.guildHall.dto;

import java.time.Instant;
import java.util.List;

public record GuildHallQuestDTO(
        Long id,
        Long journeyId,
        String title,
        String flavor,
        String description,
        String icon,
        int xp,
        int peril,
        String status,
        List<GuildHallTrialDTO> trials,
        Instant deadline,
        boolean isBoss,
        String titleReward,
        String sealedReason,
        Long prerequisiteId
) {
}
