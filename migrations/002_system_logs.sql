-- Migration 002: Tạo bảng system_logs (Lịch sử hệ thống / Audit Log)
CREATE TABLE IF NOT EXISTS system_logs (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    actor_id     UUID         REFERENCES users(id) ON DELETE SET NULL,
    actor_email  VARCHAR(255),
    actor_name   VARCHAR(150),
    actor_role   VARCHAR(20),
    module       VARCHAR(50)  NOT NULL,
    action       VARCHAR(50)  NOT NULL,
    target_type  VARCHAR(50),
    target_id    UUID,
    target_label VARCHAR(255),
    description  TEXT         NOT NULL,
    metadata     TEXT,
    ip_address   VARCHAR(45),
    status       VARCHAR(20)  NOT NULL DEFAULT 'SUCCESS',
    created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_system_logs_status CHECK (status IN ('SUCCESS', 'FAILED'))
);

CREATE INDEX IF NOT EXISTS idx_system_logs_created_at
    ON system_logs(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_system_logs_actor
    ON system_logs(actor_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_system_logs_module_action
    ON system_logs(module, action);
