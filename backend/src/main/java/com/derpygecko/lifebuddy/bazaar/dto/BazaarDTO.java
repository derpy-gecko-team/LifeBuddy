package com.derpygecko.lifebuddy.bazaar.dto;

import java.util.List;

public record BazaarDTO(PurseDTO purse, List<WareDTO> wares, String featuredId) {
}