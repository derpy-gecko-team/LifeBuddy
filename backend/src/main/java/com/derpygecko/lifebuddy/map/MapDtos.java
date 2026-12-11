package com.derpygecko.lifebuddy.map;

import com.fasterxml.jackson.annotation.JsonProperty;

import java.time.Instant;
import java.util.List;

public class MapDtos {

    public record HexTileDto(
            Long id,
            String title,
            String tileType,
            int q,
            int r,
            String status,
            int totalQuests,
            int completedQuests
    ) {}

    public record QuestDto(Long id, Long journeyId, String title, String flavor,
                           String description, String icon, int xp, int peril,
                           String status, String category, Instant startedAt,
                           Instant completedAt, Long durationMinutes,
                           List<TrialDto> trials, Instant deadline,
                           @JsonProperty("isBoss") boolean isBoss, String titleReward, String sealedReason,
                           Long prerequisiteId) {}

    public record TrialDto(Long id, String title, boolean done) {}

    public record JourneyDetailDto(
            Long id,
            String title,
            String tileType,
            int q,
            int r,
            String status,
            List<QuestDto> activeQuests,
            List<QuestDto> completedQuests
    ) {}

}