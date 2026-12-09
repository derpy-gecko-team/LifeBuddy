package com.derpygecko.lifebuddy.guildHall;

import com.derpygecko.lifebuddy.guildHall.dto.HeroProgressDTO;

public final class HeroProgressCalculator {
    private HeroProgressCalculator() {
    }

    public static HeroProgressDTO from(int totalXp, int coins) {
        int level = 1;
        int rem = totalXp;
        while (rem >= xpForLevel(level)) {
            rem -= xpForLevel(level);
            level++;
        }
        return new HeroProgressDTO(rankTitle(level), level, rem, xpForLevel(level), coins);
    }

    static int xpForLevel(int level) {
        return 100 * level;
    }

    static String rankTitle(int level) {
        if (level >= 15) return "Legend";
        if (level >= 10) return "Champion";
        if (level >= 5)  return "Adventurer";
        return "Novice";
    }
}