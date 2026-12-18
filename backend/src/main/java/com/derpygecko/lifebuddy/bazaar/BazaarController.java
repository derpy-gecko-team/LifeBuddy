package com.derpygecko.lifebuddy.bazaar;

import com.derpygecko.lifebuddy.bazaar.dto.BazaarDTO;
import com.derpygecko.lifebuddy.user.UserService;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import com.derpygecko.lifebuddy.bazaar.dto.BuyRequest;
import com.derpygecko.lifebuddy.bazaar.dto.WishlistRequest;
import com.derpygecko.lifebuddy.bazaar.dto.WornRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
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
    @PostMapping("/wares/{wareId}/buy")
    public BazaarDTO buy(Authentication authentication,
                         @PathVariable String wareId,
                         @RequestBody(required = false) BuyRequest request) {
        String dye = request == null ? null : request.dye();
        return bazaarService.buy(currentUserId(authentication), wareId, dye);
    }

    @PutMapping("/wares/{wareId}/worn")
    public BazaarDTO setWorn(Authentication authentication,
                             @PathVariable String wareId,
                             @Valid @RequestBody WornRequest request) {
        return bazaarService.setWorn(currentUserId(authentication), wareId, request.worn());
    }

    @PutMapping("/wares/{wareId}/wishlist")
    public BazaarDTO setWishlisted(Authentication authentication,
                                   @PathVariable String wareId,
                                   @Valid @RequestBody WishlistRequest request) {
        return bazaarService.setWishlisted(currentUserId(authentication), wareId, request.wishlisted());
    }

    private Long currentUserId(Authentication authentication) {
        return userService.findByEmail(authentication.getName())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"))
                .getId();
    }
}