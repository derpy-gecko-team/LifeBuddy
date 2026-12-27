package com.derpygecko.lifebuddy.bazaar.dto;

import jakarta.validation.constraints.NotNull;

public record WishlistRequest(@NotNull Boolean wishlisted) {
}