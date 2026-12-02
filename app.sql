-- ============================================================
    -- 1. USERS - TÀI KHOẢN NGƯỜI DÙNG
    -- ============================================================
    CREATE TABLE IF NOT EXISTS users (
        id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        last_name     VARCHAR(80)  NOT NULL,
        first_name    VARCHAR(50)  NOT NULL,
        email         VARCHAR(255) NOT NULL UNIQUE,
        phone         VARCHAR(20),
        password_hash VARCHAR(255) NOT NULL,
        is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
        role          VARCHAR(10)  NOT NULL DEFAULT 'USER',
        created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_users_role CHECK (role IN ('USER', 'ADMIN'))
    );

    -- ============================================================
    -- 2. USER SETTINGS - CÀI ĐẶT GIAO DIỆN
    -- ============================================================
    CREATE TABLE IF NOT EXISTS user_settings (
        user_id    UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        dark_mode  BOOLEAN   NOT NULL DEFAULT FALSE,
        updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
    );

    -- ============================================================
    -- 3. PASSWORD RESET OTPS - MÃ XÁC THỰC QUÊN MẬT KHẨU
    -- ============================================================
    CREATE TABLE IF NOT EXISTS password_reset_otps (
        id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id       UUID         NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        otp_hash      VARCHAR(255) NOT NULL,
        is_used       BOOLEAN      NOT NULL DEFAULT FALSE,
        attempt_count INTEGER      NOT NULL DEFAULT 0,
        expires_at    TIMESTAMP    NOT NULL,
        created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_otp_attempt_count CHECK (attempt_count >= 0)
    );

    -- ============================================================
    -- 4. NOTIFICATIONS - THÔNG BÁO
    -- ============================================================
    -- Lưu ý: Backend đọc động danh sách loại từ ràng buộc chk_notifications_type.
    -- Nếu muốn bật thêm loại khác (new_document, streak, quiz_result), thêm vào IN (...).
    CREATE TABLE IF NOT EXISTS notifications (
        id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id    UUID         NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        type       VARCHAR(40)  NOT NULL,
        title      VARCHAR(255) NOT NULL,
        body       TEXT,
        is_read    BOOLEAN      NOT NULL DEFAULT FALSE,
        created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_notifications_type CHECK (type IN ('reminder', 'system', 'other'))
    );

    -- ============================================================
-- 5. SUBJECTS - MÔN HỌC
    -- ============================================================
    CREATE TABLE IF NOT EXISTS subjects (
        id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        code          VARCHAR(30)  NOT NULL UNIQUE,
        name          VARCHAR(200) NOT NULL,
        display_order INTEGER      NOT NULL DEFAULT 0,
        created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
    );

    -- ============================================================
    -- 6. DOCUMENTS - TÀI LIỆU PDF
    -- ============================================================
    CREATE TABLE IF NOT EXISTS documents (
        id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        subject_id  UUID         NOT NULL REFERENCES subjects(id) ON DELETE RESTRICT,
        file_name   VARCHAR(255) NOT NULL,
        file_path   TEXT,
        total_pages INTEGER,
        created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_documents_total_pages CHECK (total_pages IS NULL OR total_pages > 0)
    );

    -- ============================================================
    -- 7. LESSONS - BÀI HỌC
    -- ============================================================
    CREATE TABLE IF NOT EXISTS lessons (
        id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        subject_id  UUID         NOT NULL REFERENCES subjects(id) ON DELETE RESTRICT,
        document_id UUID         REFERENCES documents(id) ON DELETE SET NULL,
        lesson_no   INTEGER      NOT NULL,
        title       VARCHAR(255) NOT NULL,
        created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_lessons_no CHECK (lesson_no > 0),
        CONSTRAINT uq_lessons_subject_no UNIQUE (subject_id, lesson_no)
    );

    -- ============================================================
    -- 8. USER LESSON PROGRESS - TIẾN ĐỘ HỌC BÀI
    -- ============================================================
    CREATE TABLE IF NOT EXISTS user_lesson_progress (
        user_id              UUID          NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        lesson_id            UUID          NOT NULL REFERENCES lessons(id) ON DELETE CASCADE,
        progress_percent     NUMERIC(5, 2) NOT NULL DEFAULT 0,
        last_position        INTEGER       NOT NULL DEFAULT 0,
        status               VARCHAR(20)   NOT NULL DEFAULT 'NOT_STARTED',
        last_read_at         TIMESTAMP,
        completed_at         TIMESTAMP,
        reading_time_seconds INTEGER       NOT NULL DEFAULT 0,

        PRIMARY KEY (user_id, lesson_id),

        CONSTRAINT chk_progress_percent CHECK (progress_percent >= 0 AND progress_percent <= 100),
        CONSTRAINT chk_progress_position CHECK (last_position >= 0),
        CONSTRAINT chk_progress_reading_time CHECK (reading_time_seconds >= 0),
CONSTRAINT chk_progress_status CHECK (status IN ('NOT_STARTED', 'IN_PROGRESS', 'COMPLETED'))
    );

    -- ============================================================
    -- 9. QUIZ SETS - BỘ ĐỀ THI / LUYỆN TẬP
    -- ============================================================
    CREATE TABLE IF NOT EXISTS quiz_sets (
        id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        subject_id      UUID         REFERENCES subjects(id) ON DELETE SET NULL,
        title           VARCHAR(255) NOT NULL,
        total_questions INTEGER      NOT NULL DEFAULT 0,
        time_limit      INTEGER      NOT NULL DEFAULT 20,
        created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_quiz_total_questions CHECK (total_questions >= 0),
        CONSTRAINT chk_quiz_time_limit CHECK (time_limit > 0)
    );

    -- ============================================================
    -- 10. QUESTIONS - NGÂN HÀNG CÂU HỎI
    -- ============================================================
    CREATE TABLE IF NOT EXISTS questions (
        id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        subject_id  UUID      NOT NULL REFERENCES subjects(id) ON DELETE RESTRICT,
        lesson_id   UUID      REFERENCES lessons(id) ON DELETE SET NULL,
        content     TEXT      NOT NULL,
        explanation TEXT,
        created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
    );

    -- ============================================================
    -- 11. QUIZ SET QUESTIONS - LIÊN KẾT BỘ ĐỀ & CÂU HỎI
    -- ============================================================
    CREATE TABLE IF NOT EXISTS quiz_set_questions (
        quiz_set_id    UUID    NOT NULL REFERENCES quiz_sets(id) ON DELETE CASCADE,
        question_id    UUID    NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
        question_order INTEGER NOT NULL,

        PRIMARY KEY (quiz_set_id, question_id),

        CONSTRAINT uq_quiz_question_order UNIQUE (quiz_set_id, question_order),
        CONSTRAINT chk_quiz_question_order CHECK (question_order > 0)
    );

    -- ============================================================
    -- 12. QUESTION OPTIONS - CÁC ĐÁP ÁN A/B/C/D
    -- ============================================================
    CREATE TABLE IF NOT EXISTS question_options (
        id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        question_id UUID       NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
        option_key  VARCHAR(1) NOT NULL,
        content     TEXT       NOT NULL,
        is_correct  BOOLEAN    NOT NULL DEFAULT FALSE,

        CONSTRAINT uq_question_option_key UNIQUE (question_id, option_key),
        CONSTRAINT chk_question_option_key CHECK (option_key IN ('A', 'B', 'C', 'D'))
    );

    -- ============================================================
    -- 13. QUIZ ATTEMPTS - LỊCH SỬ LÀM BÀI THI
-- ============================================================
    CREATE TABLE IF NOT EXISTS quiz_attempts (
        id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id            UUID          NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        quiz_set_id        UUID          NOT NULL REFERENCES quiz_sets(id) ON DELETE CASCADE,
        started_at         TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
        submitted_at       TIMESTAMP,
        score              NUMERIC(5, 2),
        correct_count      INTEGER,
        total_questions    INTEGER       NOT NULL DEFAULT 0,
        time_spent_seconds INTEGER,
        status             VARCHAR(20)   NOT NULL DEFAULT 'SUBMITTED',

        CONSTRAINT chk_attempt_score CHECK (score IS NULL OR (score >= 0 AND score <= 100)),
        CONSTRAINT chk_attempt_correct_count CHECK (correct_count IS NULL OR correct_count >= 0),
        CONSTRAINT chk_attempt_total_questions CHECK (total_questions >= 0),
        CONSTRAINT chk_attempt_time CHECK (time_spent_seconds IS NULL OR time_spent_seconds >= 0),
        CONSTRAINT chk_attempt_status CHECK (status IN ('IN_PROGRESS', 'SUBMITTED', 'AUTO_SUBMITTED', 'ABANDONED'))
    );

    -- ============================================================
    -- 14. QUIZ ANSWERS - CHI TIẾT ĐÁP ÁN ĐÃ CHỌN
    -- ============================================================
    CREATE TABLE IF NOT EXISTS quiz_answers (
        id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        attempt_id         UUID      NOT NULL REFERENCES quiz_attempts(id) ON DELETE CASCADE,
        question_id        UUID      NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
        selected_option_id UUID      REFERENCES question_options(id) ON DELETE SET NULL,
        is_correct         BOOLEAN,
        answered_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT uq_attempt_question UNIQUE (attempt_id, question_id)
    );

    -- ============================================================
    -- 15. INDEXES - TỐI ƯU TRUY VẤN
    -- ============================================================
    CREATE INDEX IF NOT EXISTS idx_documents_subject
        ON documents(subject_id);

    CREATE INDEX IF NOT EXISTS idx_lessons_subject
        ON lessons(subject_id, lesson_no);

    CREATE INDEX IF NOT EXISTS idx_progress_user
        ON user_lesson_progress(user_id);

    CREATE INDEX IF NOT EXISTS idx_attempts_user
        ON quiz_attempts(user_id, submitted_at DESC);

    CREATE INDEX IF NOT EXISTS idx_attempts_quiz
        ON quiz_attempts(quiz_set_id);

    CREATE INDEX IF NOT EXISTS idx_answers_attempt
        ON quiz_answers(attempt_id);

    CREATE INDEX IF NOT EXISTS idx_notifications_user
        ON notifications(user_id, created_at DESC);

    CREATE INDEX IF NOT EXISTS idx_otp_user
        ON password_reset_otps(user_id, created_at DESC);
-- ============================================================
    -- 16. TRIGGER TỰ ĐỘNG CẬP NHẬT updated_at
    -- ============================================================
    CREATE OR REPLACE FUNCTION set_updated_at()
    RETURNS TRIGGER AS $$
    BEGIN
        NEW.updated_at = CURRENT_TIMESTAMP;
        RETURN NEW;
    END;
    $$ LANGUAGE plpgsql;

    DROP TRIGGER IF EXISTS trg_users_updated_at ON users;
    CREATE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

    DROP TRIGGER IF EXISTS trg_documents_updated_at ON documents;
    CREATE TRIGGER trg_documents_updated_at
    BEFORE UPDATE ON documents
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

    DROP TRIGGER IF EXISTS trg_user_settings_updated_at ON user_settings;
    CREATE TRIGGER trg_user_settings_updated_at
    BEFORE UPDATE ON user_settings
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();



select * from users
select * from subjects
select * from documents
select * from lessons
select * from user_lesson_progress
select * from user_settings
select * from quiz_sets
select * from questions
select * from question_options
select * from quiz_set_questions
select * from notifications

select * from quiz_attempts
select * from quiz_answers