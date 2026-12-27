CREATE TABLE chat_messages (
                               id         BIGSERIAL PRIMARY KEY,
                               user_id    BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                               author     VARCHAR(10) NOT NULL,
                               text       TEXT NOT NULL,
                               created_at TIMESTAMP NOT NULL DEFAULT NOW(),
                               CONSTRAINT chk_chat_messages_author CHECK (author IN ('HERO', 'BUDDY'))
);

CREATE INDEX idx_chat_messages_user ON chat_messages (user_id, id);