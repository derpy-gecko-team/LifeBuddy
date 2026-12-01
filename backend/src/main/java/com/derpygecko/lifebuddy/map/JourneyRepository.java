package com.derpygecko.lifebuddy.map;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface JourneyRepository extends JpaRepository<Journey, Long> {
    List<Journey> findByUserId(Long userId);

    Optional<Journey> findByIdAndUserId(Long id, Long userId);

}