ALTER TABLE quests
    ADD COLUMN xp INT NOT NULL DEFAULT 0,
    ADD COLUMN peril INT NOT NULL DEFAULT 1,
    ADD COLUMN deadline TIMESTAMP,
    ADD COLUMN is_boss BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN description TEXT,
    ADD COLUMN flavor VARCHAR(255),
    ADD COLUMN icon VARCHAR(255),
    ADD COLUMN prerequisite_id BIGINT;

UPDATE quests
SET status = CASE
    WHEN status = 'ACTIVE' THEN 'OPEN'
    WHEN status = 'COMPLETED' THEN 'FULFILLED'
    ELSE status
END;

ALTER TABLE quests
    ADD CONSTRAINT fk_quests_prerequisite
        FOREIGN KEY (prerequisite_id) REFERENCES quests(id) ON DELETE SET NULL,
    ADD CONSTRAINT chk_quests_peril CHECK (peril BETWEEN 1 AND 3),
    ADD CONSTRAINT chk_quests_xp CHECK (xp >= 0),
    ADD CONSTRAINT chk_quests_status CHECK (status IN ('OPEN', 'SWORN', 'SEALED', 'FULFILLED')),
    ALTER COLUMN status SET DEFAULT 'OPEN';

ALTER TABLE journeys
    ADD COLUMN emblem VARCHAR(255),
    ADD COLUMN quote VARCHAR(255),
    ADD COLUMN bounty_xp INT NOT NULL DEFAULT 0,
    ADD CONSTRAINT chk_journeys_bounty_xp CHECK (bounty_xp >= 0);

CREATE TABLE quest_trials (
    id BIGSERIAL PRIMARY KEY,
    quest_id BIGINT NOT NULL REFERENCES quests(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    done BOOLEAN NOT NULL DEFAULT FALSE
);

ALTER TABLE users
    ADD COLUMN level INT NOT NULL DEFAULT 1,
    ADD COLUMN xp INT NOT NULL DEFAULT 0,
    ADD COLUMN coins INT NOT NULL DEFAULT 0,
    ADD CONSTRAINT chk_users_level CHECK (level >= 1),
    ADD CONSTRAINT chk_users_xp CHECK (xp >= 0),
    ADD CONSTRAINT chk_users_coins CHECK (coins >= 0);
