package com.derpygecko.lifebuddy.bazaar;

import com.derpygecko.lifebuddy.bazaar.dto.BazaarDTO;
import com.derpygecko.lifebuddy.user.UserService;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/bazaar")
public class BazaarController {

    private final BazaarService bazaarService;
    private final UserService userService;

    public BazaarController(BazaarService bazaarService, UserService userService) {
        this.bazaarService = bazaarService;
        this.userService = userService;
    }

    @GetMapping
    public BazaarDTO getBazaar(Authentication authentication) {
        return bazaarService.getBazaar(currentUserId(authentication));
    }

    private Long currentUserId(Authentication authentication) {
        return userService.findByEmail(authentication.getName())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"))
                .getId();
    }
}