package com.derpygecko.lifebuddy.guildHall;

import com.derpygecko.lifebuddy.guildHall.dto.HeroProgressDTO;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class HeroProgressCalculatorTest {
    @Test
    void calculatesProgressForNewHero() {
        assertThat(HeroProgressCalculator.from(0, 0))
                .isEqualTo(new HeroProgressDTO("Novice", 1, 0, 100, 0));
    }

    @Test
    void calculatesProgressWithinCurrentLevel() {
        assertThat(HeroProgressCalculator.from(150, 30))
                .isEqualTo(new HeroProgressDTO("Novice", 2, 50, 200, 30));
    }

    @Test
    void movesToNextLevelAtExactThreshold() {
        assertThat(HeroProgressCalculator.from(100, 0))
                .isEqualTo(new HeroProgressDTO("Novice", 2, 0, 200, 0));
    }
}
