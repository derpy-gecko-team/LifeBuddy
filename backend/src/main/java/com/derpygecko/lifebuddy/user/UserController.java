package com.derpygecko.lifebuddy.user;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@RestController
@RequestMapping("/api/users")
@RequiredArgsConstructor
public class UserController {
    private final UserService userService;

    @GetMapping("/preferences")
    public List<UserPreferenceDTO> getUserPreferences() {
        Long authenticatedUserId = requireAuthenticatedUserId();
        return userService.getUserPreferencesByUserId(authenticatedUserId).stream()
                .map(preference -> new UserPreferenceDTO(
                        preference.getPreferenceType(),
                        preference.getValue()
                ))
                .toList();
    }

    @PutMapping("/preferences")
    public ResponseEntity<Void> addUserPreference(
            @Valid @RequestBody UserPreferenceRequest request
    ) {
        userService.addUserPreference(
                requireAuthenticatedUserId(),
                request.preferenceType(),
                request.value()
        );
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/preferences")
    public ResponseEntity<Void> removeUserPreference(
            @Valid @RequestBody UserPreferenceRequest request
    ) {
        userService.removeUserPreference(
                requireAuthenticatedUserId(),
                request.preferenceType(),
                request.value()
        );
        return ResponseEntity.noContent().build();
    }

    private Long requireAuthenticatedUserId() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null
                || !authentication.isAuthenticated()
                || authentication instanceof AnonymousAuthenticationToken) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Authentication required");
        }

        User user = userService.findByEmail(authentication.getName())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED,
                        "Authenticated user no longer exists"
                ));
        return user.getId();
    }

    @GetMapping("/me")
    public ResponseEntity<UserCabinProfile> getUserCabinProfile(Authentication authentication) {
        Long currentUserId = currentUserId(authentication);
        return ResponseEntity.ok(userService.getUserCabinProfile(currentUserId));
    }

    @PatchMapping("/me")
    public ResponseEntity<UserCabinProfile> updateUsername(
            @Valid @RequestBody UpdateUsernameRequest request,
            Authentication authentication
    ) {
        Long currentUserId = currentUserId(authentication);
        User newUser = userService.updateUsername(currentUserId, request.username());
        return ResponseEntity.ok(new UserCabinProfile(newUser.getId(), newUser.getUsername(), newUser.getEmail(), newUser.getCreatedAt()));
    }

    private Long currentUserId(Authentication authentication) {
        return userService.findByEmail(authentication.getName())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found"))
                .getId();
    }
}
