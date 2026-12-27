package com.derpygecko.lifebuddy.guide;

import org.junit.jupiter.api.Test;
import org.springframework.data.domain.PageRequest;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class ChatHistoryServiceTest {

    private final ChatMessageRepository repository = mock(ChatMessageRepository.class);
    private final ChatHistoryService service = new ChatHistoryService(repository);

    @Test
    void recordsTheUserMessageAndTheReply() {
        service.record(1L, "I went for a run", "Great job!");

        verify(repository, times(2)).save(any(ChatMessage.class));
    }

    @Test
    void recentReturnsOldestFirst() {
        ChatMessage newest = new ChatMessage(1L, ChatAuthor.BUDDY, "Great job!");
        ChatMessage oldest = new ChatMessage(1L, ChatAuthor.HERO, "I went for a run");
        when(repository.findByUserIdOrderByIdDesc(eq(1L), any())).thenReturn(List.of(newest, oldest));

        assertThat(service.recent(1L, 10)).containsExactly(oldest, newest);
    }

    @Test
    void recentNeverAsksForMoreThanTheMaximum() {
        when(repository.findByUserIdOrderByIdDesc(eq(1L), any())).thenReturn(List.of());

        service.recent(1L, 10_000);

        verify(repository).findByUserIdOrderByIdDesc(1L, PageRequest.of(0, ChatHistoryService.MAX_LIMIT));
    }
}