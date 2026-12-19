package com.derpygecko.lifebuddy.user;

import java.sql.Timestamp;

public record UserCabinProfile(Long id, String username, String email, Timestamp createdAt) {

}
