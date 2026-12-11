package com.derpygecko.lifebuddy.guildhall.dto;

import com.fasterxml.jackson.annotation.JsonProperty;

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
        @JsonProperty("isBoss") boolean isBoss,
        String titleReward,
        String sealedReason,
        Long prerequisiteId
) {
}
