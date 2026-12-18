package com.derpygecko.lifebuddy.guide;

import com.derpygecko.lifebuddy.ai.AiClientService;
import com.derpygecko.lifebuddy.auth.JwtAuthFilter;
import com.derpygecko.lifebuddy.auth.JwtService;
import com.derpygecko.lifebuddy.config.SecurityConfig;
import com.derpygecko.lifebuddy.user.User;
import com.derpygecko.lifebuddy.user.UserService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.Optional;

import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(
        controllers = GuideController.class,
        properties = {
                "ai.mock=true",
                "jwt.secret=AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=",
                "jwt.expiration-ms=900000"
        }
)
@Import({
    SecurityConfig.class,
    JwtAuthFilter.class,
    JwtService.class,
    GuideService.class
})
class GuideControllerHttpTest {
    private static final String EMAIL = "guide-test@example.com";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JwtService jwtService;

    @MockitoBean
    private UserService userService;

    @MockitoBean
    private AiClientService aiClientService;

    @MockitoBean
    private QuestGateway questGateway;

    @MockitoBean
    private ChatHistoryService chatHistoryService;

    @BeforeEach
    void setUpUserLookup() {
        User user = new User();
        user.setId(42L);
        user.setEmail(EMAIL);

        when(userService.findByEmail(EMAIL)).thenReturn(Optional.of(user));
    }

    @Test
    void interactWithoutTokenReturnsUnauthorized() throws Exception {
        mockMvc.perform(post("/api/guide/interact")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"userText\":\"hello\"}"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void interactWithEmptyTextReturnsCommonBadRequestBody() throws Exception {
        mockMvc.perform(post("/api/guide/interact")
                        .header(HttpHeaders.AUTHORIZATION, bearerToken())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"userText\":\"\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.error").value("Bad Request"))
                .andExpect(jsonPath("$.message").isNotEmpty())
                .andExpect(jsonPath("$.timestamp").isNotEmpty());
    }

    @Test
    void interactWithValidTextReturnsMockGuideMessage() throws Exception {
        mockMvc.perform(post("/api/guide/interact")
                        .header(HttpHeaders.AUTHORIZATION, bearerToken())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"userText\":\"I completed the gym quest and did 1 pullup\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.guideMessage")
                        .value("(mock) Great, I heard: \"I completed the gym quest and did 1 pullup\". Keep going!"));
        verifyNoInteractions(aiClientService);
    }

    private String bearerToken() {
        return "Bearer " + jwtService.generateToken(EMAIL);
    }
}
