ALTER TABLE users
    ADD COLUMN moonstones INT NOT NULL DEFAULT 0,
    ADD CONSTRAINT chk_users_moonstones CHECK (moonstones >= 0);

CREATE TABLE wares (
                       id         VARCHAR(50) PRIMARY KEY,
                       name       VARCHAR(255) NOT NULL,
                       category   VARCHAR(20) NOT NULL,
                       rarity     VARCHAR(20) NOT NULL,
                       price      INT NOT NULL,
                       currency   VARCHAR(20) NOT NULL,
                       slot       VARCHAR(20),
                       dyes       VARCHAR(100),
                       limited    BOOLEAN NOT NULL DEFAULT FALSE,
                       featured   BOOLEAN NOT NULL DEFAULT FALSE,
                       sort_order INT NOT NULL,
                       CONSTRAINT chk_wares_price CHECK (price >= 0),
                       CONSTRAINT chk_wares_currency CHECK (currency IN ('gold', 'moonstones'))
);

CREATE TABLE user_wares (
                            id         BIGSERIAL PRIMARY KEY,
                            user_id    BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                            ware_id    VARCHAR(50) NOT NULL REFERENCES wares(id),
                            owned      BOOLEAN NOT NULL DEFAULT FALSE,
                            worn       BOOLEAN NOT NULL DEFAULT FALSE,
                            wishlisted BOOLEAN NOT NULL DEFAULT FALSE,
                            dye        VARCHAR(20),
                            CONSTRAINT uq_user_wares UNIQUE (user_id, ware_id)
);

INSERT INTO wares (id, name, category, rarity, price, currency, slot, dyes, limited, featured, sort_order) VALUES
                                                                                                               ('moon-owl', 'Moon Owl', 'creature', 'legendary', 2400, 'gold', 'creature', NULL, TRUE, TRUE, 1),
                                                                                                               ('old-wizard', 'The Old Wizard', 'buddy', 'common', 0, 'gold', 'buddy', NULL, FALSE, FALSE, 2),
                                                                                                               ('tower-princess', 'The Tower Princess', 'buddy', 'rare', 600, 'gold', 'buddy', NULL, FALSE, FALSE, 3),
                                                                                                               ('wizards-hat', 'Wizard’s Hat', 'avatar', 'rare', 450, 'gold', 'head', 'indigo,brick,moss,umber', FALSE, FALSE, 4),
                                                                                                               ('ironclad-helm', 'Ironclad Helm', 'avatar', 'common', 180, 'gold', 'head', NULL, FALSE, FALSE, 5),
                                                                                                               ('dragon-egg', 'Dragon Egg', 'creature', 'legendary', 35, 'moonstones', 'creature', NULL, FALSE, FALSE, 6),
                                                                                                               ('crimson-cloak', 'Crimson Cloak', 'cosmetic', 'rare', 380, 'gold', 'cape', 'brick,indigo,moss,umber', FALSE, FALSE, 7),
                                                                                                               ('starlit-frame', 'Starlit Frame', 'avatar', 'rare', 320, 'gold', 'frame', NULL, FALSE, FALSE, 8),
                                                                                                               ('title-ironclad', 'Title: “Ironclad”', 'title', 'common', 150, 'gold', 'title', NULL, FALSE, FALSE, 9),
                                                                                                               ('avatar-rogue', 'Hooded Rogue', 'avatar', 'rare', 900, 'gold', 'hero', NULL, FALSE, FALSE, 10),
                                                                                                               ('avatar-forager', 'Burrow Forager', 'avatar', 'rare', 850, 'gold', 'hero', NULL, FALSE, FALSE, 11),
                                                                                                               ('avatar-mage', 'Wisp Mage', 'avatar', 'legendary', 28, 'moonstones', 'hero', NULL, FALSE, FALSE, 12),
                                                                                                               ('avatar-wolf', 'Wolf Knight', 'avatar', 'legendary', 2200, 'gold', 'hero', NULL, FALSE, FALSE, 13),
                                                                                                               ('avatar-bard', 'Horned Bard', 'avatar', 'rare', 950, 'gold', 'hero', NULL, FALSE, FALSE, 14),
                                                                                                               ('avatar-ranger', 'Frost Ranger', 'avatar', 'rare', 1000, 'gold', 'hero', NULL, FALSE, FALSE, 15),
                                                                                                               ('potion-ruby', 'Ruby Tonic', 'potion', 'common', 60, 'gold', NULL, NULL, FALSE, FALSE, 16),
                                                                                                               ('potion-moonlit', 'Moonlit Draught', 'potion', 'rare', 260, 'gold', NULL, NULL, FALSE, FALSE, 17),
                                                                                                               ('potion-amber', 'Amber Elixir', 'potion', 'legendary', 12, 'moonstones', NULL, NULL, FALSE, FALSE, 18),
                                                                                                               ('crystal-red', 'Ember Crystal', 'trinket', 'rare', 240, 'gold', NULL, NULL, FALSE, FALSE, 19),
                                                                                                               ('chipped-sword', 'Chipped Sword', 'trinket', 'common', 120, 'gold', NULL, NULL, FALSE, FALSE, 20),
                                                                                                               ('oak-shield', 'Oak Shield', 'trinket', 'common', 140, 'gold', NULL, NULL, FALSE, FALSE, 21),
                                                                                                               ('brass-key', 'Brass Key', 'trinket', 'rare', 300, 'gold', NULL, NULL, FALSE, FALSE, 22),
                                                                                                               ('sealed-letter', 'Sealed Letter', 'trinket', 'common', 90, 'gold', NULL, NULL, FALSE, FALSE, 23),
                                                                                                               ('mushrooms', 'Twin Toadstools', 'trinket', 'common', 70, 'gold', NULL, NULL, FALSE, FALSE, 24),
                                                                                                               ('gem-skull', 'Gem-eyed Skull', 'trinket', 'rare', 420, 'gold', NULL, NULL, FALSE, FALSE, 25),
                                                                                                               ('ruby-amulet', 'Ruby Amulet', 'trinket', 'legendary', 30, 'moonstones', NULL, NULL, FALSE, FALSE, 26),
                                                                                                               ('locked-tome', 'Locked Tome', 'trinket', 'rare', 500, 'gold', NULL, NULL, FALSE, FALSE, 27);