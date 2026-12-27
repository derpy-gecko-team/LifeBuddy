package com.derpygecko.lifebuddy.guide;

import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

@Service
@RequiredArgsConstructor
public class ChatHistoryService {

    static final int MAX_LIMIT = 100;

    private final ChatMessageRepository repository;

    /** Saves one exchange: what the user wrote and what the Buddy answered. */
    @Transactional
    public void record(Long userId, String userText, String reply) {
        repository.save(new ChatMessage(userId, ChatAuthor.HERO, userText));
        repository.save(new ChatMessage(userId, ChatAuthor.BUDDY, reply));
    }

    /** The user's last messages, oldest first. Also used to give the AI context (#62). */
    @Transactional(readOnly = true)
    public List<ChatMessage> recent(Long userId, int limit) {
        int size = Math.clamp(limit, 1, MAX_LIMIT);
        List<ChatMessage> messages =
                new ArrayList<>(repository.findByUserIdOrderByIdDesc(userId, PageRequest.of(0, size)));
        Collections.reverse(messages);
        return messages;
    }
}