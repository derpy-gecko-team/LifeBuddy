package com.derpygecko.lifebuddy.guide.dto;

import com.derpygecko.lifebuddy.guide.ChatMessage;

import java.time.Instant;
import java.util.Locale;

public record ChatMessageDto(Long id, String author, String text, Instant sentAt) {

    public static ChatMessageDto from(ChatMessage message) {
        return new ChatMessageDto(
                message.getId(),
                message.getAuthor().name().toLowerCase(Locale.ROOT),
                message.getText(),
                message.getCreatedAt());
    }
}