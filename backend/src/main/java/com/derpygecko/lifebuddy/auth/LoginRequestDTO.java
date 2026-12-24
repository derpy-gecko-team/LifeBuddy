package com.derpygecko.lifebuddy.auth;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class LoginRequestDTO {
    @NotBlank(message = "Identifier cannot be blank")
    String identifier;

    @NotBlank(message = "Password cannot be blank")
    @Size(max = 72, message = "Password is too long")
    String password;
}
