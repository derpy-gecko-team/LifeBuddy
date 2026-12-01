package com.derpygecko.lifebuddy.map;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface QuestRepository extends JpaRepository<Quest, Long> {
    List<Quest> findByJourneyUserIdAndStatus(Long userId, String status);

    Optional<Quest> findByIdAndJourneyUserId(Long id, Long userId);
}