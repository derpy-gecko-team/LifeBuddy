package com.derpygecko.lifebuddy.guildhall;

import com.derpygecko.lifebuddy.guildhall.dto.GuildHallDTO;
import com.derpygecko.lifebuddy.guildhall.dto.SetTrialDoneRequest;
import com.derpygecko.lifebuddy.user.UserService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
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
        return guildHallService.getGuildHallData(currentUserId(authentication));
    }

    @PostMapping("/quests/{questId}/oath")
    public GuildHallDTO swearOath(Authentication authentication, @PathVariable Long questId) {
        return guildHallService.swearOath(currentUserId(authentication), questId);
    }

    @DeleteMapping("/quests/{questId}/oath")
    public GuildHallDTO abandonOath(Authentication authentication, @PathVariable Long questId) {
        return guildHallService.abandonOath(currentUserId(authentication), questId);
    }

    @PatchMapping("/quests/{questId}/trials/{trialId}")
    public GuildHallDTO setTrialDone(Authentication authentication,
                                     @PathVariable Long questId,
                                     @PathVariable Long trialId,
                                     @Valid @RequestBody SetTrialDoneRequest request) {
        return guildHallService.setTrialDone(currentUserId(authentication), questId, trialId, request.done());
    }

    @PostMapping("/quests/{questId}/claim")
    public GuildHallDTO claimBounty(Authentication authentication, @PathVariable Long questId) {
        return guildHallService.claimBounty(currentUserId(authentication), questId);
    }

    private Long currentUserId(Authentication authentication) {
        return userService.findByEmail(authentication.getName())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"))
                .getId();
    }
}