package com.derpygecko.lifebuddy.bazaar.dto;

import java.time.Instant;
import java.util.List;

public record WareDTO(
        String id,
        String name,
        String category,
        String rarity,
        PriceDTO price,
        String slot,
        List<String> dyes,
        String dye,
        long sold,
        boolean owned,
        boolean worn,
        boolean wishlisted,
        Instant leavesAt
) {
}