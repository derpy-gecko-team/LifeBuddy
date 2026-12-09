package com.derpygecko.lifebuddy.guildHall.dto;

import java.util.List;

public record GuildHallDTO(HeroProgressDTO hero, List<GuildHallJourneyDTO> journeys, long newToday) {
}
