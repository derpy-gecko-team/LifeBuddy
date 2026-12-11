package com.derpygecko.lifebuddy.guildhall;

import com.derpygecko.lifebuddy.guildhall.dto.GuildHallDTO;
import com.derpygecko.lifebuddy.user.UserService;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/guild-hall")
public class GuildHallController {
    private final GuildHallService guildHallService;
    private final UserService userService;

    public GuildHallController(GuildHallService guildHallService, UserService userService) {
        this.guildHallService = guildHallService;
        this.userService = userService;
    }

    @GetMapping
    public GuildHallDTO getGuildHallInfo(Authentication authentication) {
        Long userId = userService.findByEmail(authentication.getName())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"))
                .getId();

        return guildHallService.getGuildHallData(userId);
    }
}
