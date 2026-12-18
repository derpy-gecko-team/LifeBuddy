package com.derpygecko.lifebuddy.bazaar;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.List;

@Entity
@Table(name = "wares")
@Getter
@Setter
@NoArgsConstructor
public class Ware {
    @Id
    private String id;

    @Column(nullable = false)
    private String name;

    @Column(nullable = false)
    private String category;

    @Column(nullable = false)
    private String rarity;

    @Column(nullable = false)
    private int price;

    @Column(nullable = false)
    private String currency;

    private String slot;

    /** Comma separated, the first one is the default dye. */
    private String dyes;

    @Column(nullable = false)
    private boolean limited;

    @Column(nullable = false)
    private boolean featured;

    @Column(name = "sort_order", nullable = false)
    private int sortOrder;

    public List<String> dyeList() {
        return dyes == null || dyes.isBlank() ? List.of() : List.of(dyes.split(","));
    }

    public boolean isWearable() {
        return slot != null;
    }
}