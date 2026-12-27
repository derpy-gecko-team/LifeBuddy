package com.derpygecko.lifebuddy.user;

import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class UserServiceTest {
    private final UserRepository userRepository = mock(UserRepository.class);
    private final UserPreferenceRepository userPreferenceRepository = mock(UserPreferenceRepository.class);
    private final UserService userService = new UserService(userRepository, userPreferenceRepository);

    @Test
    void updateUsernameTrimsUsername() {
        User user = new User("old-name", "user@example.com", "hash");
        user.setId(42L);
        when(userRepository.findById(42L)).thenReturn(Optional.of(user));
        when(userRepository.findByUsername("new-name")).thenReturn(Optional.empty());
        when(userRepository.saveAndFlush(any(User.class))).thenAnswer(invocation -> invocation.getArgument(0));

        User updatedUser = userService.updateUsername(42L, "  new-name  ");

        assertEquals("new-name", updatedUser.getUsername());
    }

    @Test
    void updateUsernameRejectsAnotherUsersTakenName() {
        User user = new User("old-name", "user@example.com", "hash");
        user.setId(42L);
        User otherUser = new User("taken-name", "other@example.com", "hash");
        otherUser.setId(99L);
        when(userRepository.findById(42L)).thenReturn(Optional.of(user));
        when(userRepository.findByUsername("taken-name")).thenReturn(Optional.of(otherUser));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> userService.updateUsername(42L, "taken-name")
        );

        assertEquals(409, exception.getStatusCode().value());
    }

    @Test
    void getUserCabinProfileReturnsNotFoundStatusForMissingUser() {
        when(userRepository.findById(42L)).thenReturn(Optional.empty());

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> userService.getUserCabinProfile(42L)
        );

        assertEquals(404, exception.getStatusCode().value());
        assertEquals("User not found", exception.getReason());
    }

    @Test
    void updateUsernameReturnsNotFoundStatusForMissingUser() {
        when(userRepository.findById(42L)).thenReturn(Optional.empty());

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> userService.updateUsername(42L, "new-name")
        );

        assertEquals(404, exception.getStatusCode().value());
        assertEquals("User not found", exception.getReason());
    }
}
