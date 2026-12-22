package com.derpygecko.lifebuddy.guide;

import com.derpygecko.lifebuddy.guide.dto.ChatMessageDto;
import com.derpygecko.lifebuddy.guide.dto.InteractionResponse;
import com.derpygecko.lifebuddy.guide.dto.UserSpeechRequest;
import com.derpygecko.lifebuddy.user.UserService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@RestController
@RequestMapping("/api/guide")
public class GuideController {

    private final GuideService guideService;
    private final ChatHistoryService chatHistory;
    private final UserService userService;

    public GuideController(GuideService guideService, ChatHistoryService chatHistory, UserService userService) {
        this.guideService = guideService;
        this.chatHistory = chatHistory;
        this.userService = userService;
    }

    @PostMapping("/interact")
    public InteractionResponse interact(@Valid @RequestBody UserSpeechRequest request,
                                        Authentication authentication) {
        return guideService.interact(currentUserId(authentication), request.userText());
    }

    @GetMapping("/history")
    public List<ChatMessageDto> history(@RequestParam(defaultValue = "50") int limit,
                                        Authentication authentication) {
        return chatHistory.recent(currentUserId(authentication), limit).stream()
                .map(ChatMessageDto::from)
                .toList();
    }

    private Long currentUserId(Authentication authentication) {
        return userService.findByEmail(authentication.getName())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"))
                .getId();
    }
}