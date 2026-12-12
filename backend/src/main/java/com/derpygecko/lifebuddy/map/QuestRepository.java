package com.derpygecko.lifebuddy.map;

import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface QuestRepository extends JpaRepository<Quest, Long> {
    Optional<Quest> findByIdAndJourneyUserId(Long id, Long userId);

    List<Quest> findByJourneyUserIdAndStatusIn(Long userId, Collection<QuestStatus> statuses);

    long countByJourneyUserIdAndStartedAtAfter(Long userId, Instant since);

    List<Quest> findByPrerequisiteIdAndStatus(Long prerequisiteId, QuestStatus status);
}