package com.derpygecko.lifebuddy.map;

import com.derpygecko.lifebuddy.user.User;
import com.derpygecko.lifebuddy.user.UserService;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;

@Service
public class QuestCompletionService {
    private final QuestRepository questRepository;
    private final UserService userService;

    public QuestCompletionService(QuestRepository questRepository, UserService userService) {
        this.questRepository = questRepository;
        this.userService = userService;
    }

    @Transactional
    public void complete(Long userId, Quest quest) {
        if (quest.getStatus() != QuestStatus.OPEN && quest.getStatus() != QuestStatus.SWORN) {
            throw conflict("Only active quests can be completed.");
        }
        if (!quest.getTrials().stream().allMatch(QuestTrial::isDone)) {
            throw conflict("Finish every trial before completing the quest.");
        }

        quest.setStatus(QuestStatus.FULFILLED);
        quest.setCompletedAt(Instant.now());
        int reward = quest.getXp();

        for (Quest dependent : questRepository.findByPrerequisiteIdAndStatus(quest.getId(), QuestStatus.SEALED)) {
            dependent.setStatus(QuestStatus.OPEN);
        }

        Journey journey = quest.getJourney();
        if (journey != null
                && journey.getQuests() != null
                && journey.getQuests().stream().allMatch(q -> q.getStatus() == QuestStatus.FULFILLED)) {
            reward += journey.getBountyXp();
        }

        User user = userService.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "User not found"));
        user.setXp(user.getXp() + reward);
    }

    private static ResponseStatusException conflict(String message) {
        return new ResponseStatusException(HttpStatus.CONFLICT, message);
    }
}
