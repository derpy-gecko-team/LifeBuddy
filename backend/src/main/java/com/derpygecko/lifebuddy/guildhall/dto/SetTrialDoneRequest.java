package com.derpygecko.lifebuddy.guildhall.dto;

import jakarta.validation.constraints.NotNull;

public record SetTrialDoneRequest(@NotNull Boolean done) {
}