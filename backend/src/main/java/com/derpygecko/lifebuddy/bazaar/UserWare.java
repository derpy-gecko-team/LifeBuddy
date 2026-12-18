package com.derpygecko.lifebuddy.bazaar;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "user_wares")
@Getter
@Setter
@NoArgsConstructor
public class UserWare {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id", nullable = false)
    private Long userId;

    @Column(name = "ware_id", nullable = false)
    private String wareId;

    @Column(nullable = false)
    private boolean owned;

    @Column(nullable = false)
    private boolean worn;

    @Column(nullable = false)
    private boolean wishlisted;

    private String dye;

    public UserWare(Long userId, String wareId) {
        this.userId = userId;
        this.wareId = wareId;
    }
}