package com.derpygecko.lifebuddy.map;

import com.derpygecko.lifebuddy.user.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@RestController
@RequestMapping("/api/map")
@RequiredArgsConstructor
public class MapController {

    private final MapService mapService;
    private final UserService userService;

    @GetMapping
    public List<MapDtos.HexTileDto> getMap(Authentication authentication) {
        return mapService.getUserMap(currentUserId(authentication));
    }

    @GetMapping("/journeys/{journeyId}")
    public MapDtos.JourneyDetailDto getJourneyDetails(@PathVariable Long journeyId,
                                                      Authentication authentication) {
        return mapService.getJourneyDetails(currentUserId(authentication), journeyId);
    }

    @PatchMapping("/quests/{questId}/complete")
    public void completeQuest(@PathVariable Long questId, Authentication authentication) {
        mapService.completeQuest(currentUserId(authentication), questId);
    }

    private Long currentUserId(Authentication authentication) {
        return userService.findByEmail(authentication.getName())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"))
                .getId();
    }
}