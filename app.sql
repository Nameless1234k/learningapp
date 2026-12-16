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
        role          VARCHAR(20)  NOT NULL DEFAULT 'USER',
        created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_users_role CHECK (role IN ('USER', 'LECTURER', 'ADMIN'))
    );

    -- ============================================================
    -- 2. SUBJECTS - MÔN HỌC
    -- ============================================================
    CREATE TABLE IF NOT EXISTS subjects (
        id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        code          VARCHAR(30)  NOT NULL UNIQUE,
        name          VARCHAR(200) NOT NULL,
        display_order INTEGER      NOT NULL DEFAULT 0,
        created_by    UUID         REFERENCES users(id) ON DELETE SET NULL,
        updated_by    UUID         REFERENCES users(id) ON DELETE SET NULL,
        created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
    );

    -- ============================================================
    -- 3. DOCUMENTS - TÀI LIỆU PDF
    -- ============================================================
    CREATE TABLE IF NOT EXISTS documents (
        id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        subject_id  UUID         NOT NULL REFERENCES subjects(id) ON DELETE RESTRICT,
        file_name   VARCHAR(255) NOT NULL,
        file_path   TEXT,
        total_pages INTEGER,
        created_by  UUID         REFERENCES users(id) ON DELETE SET NULL,
        updated_by  UUID         REFERENCES users(id) ON DELETE SET NULL,
        created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_documents_total_pages CHECK (total_pages IS NULL OR total_pages > 0)
    );

    -- ============================================================
    -- 4. LESSONS - BÀI HỌC
    -- ============================================================
    CREATE TABLE IF NOT EXISTS lessons (
        id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        subject_id  UUID         NOT NULL REFERENCES subjects(id) ON DELETE RESTRICT,
        document_id UUID         REFERENCES documents(id) ON DELETE SET NULL,
        lesson_no   INTEGER      NOT NULL,
        title       VARCHAR(255) NOT NULL,
        created_by  UUID         REFERENCES users(id) ON DELETE SET NULL,
        updated_by  UUID         REFERENCES users(id) ON DELETE SET NULL,
        created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_lessons_no CHECK (lesson_no > 0),
        CONSTRAINT uq_lessons_subject_no UNIQUE (subject_id, lesson_no)
    );

    -- ============================================================
    -- 5. USER LESSON PROGRESS - TIẾN ĐỘ HỌC BÀI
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
    -- 6. USER SETTINGS - CÀI ĐẶT GIAO DIỆN
    -- ============================================================
    CREATE TABLE IF NOT EXISTS user_settings (
        user_id    UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        dark_mode  BOOLEAN   NOT NULL DEFAULT FALSE,
        updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
    );

    -- ============================================================
    -- 7. QUIZ SETS - BỘ ĐỀ THI / LUYỆN TẬP
    -- ============================================================
    CREATE TABLE IF NOT EXISTS quiz_sets (
        id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        subject_id      UUID         REFERENCES subjects(id) ON DELETE SET NULL,
        title           VARCHAR(255) NOT NULL,
        total_questions INTEGER      NOT NULL DEFAULT 0,
        time_limit      INTEGER      NOT NULL DEFAULT 20,
        created_by      UUID         REFERENCES users(id) ON DELETE SET NULL,
        updated_by      UUID         REFERENCES users(id) ON DELETE SET NULL,
        created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_quiz_total_questions CHECK (total_questions >= 0),
        CONSTRAINT chk_quiz_time_limit CHECK (time_limit > 0)
    );

    -- ============================================================
    -- 8. QUESTIONS - NGÂN HÀNG CÂU HỎI
    -- ============================================================
    CREATE TABLE IF NOT EXISTS questions (
        id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        subject_id  UUID      NOT NULL REFERENCES subjects(id) ON DELETE RESTRICT,
        lesson_id   UUID      REFERENCES lessons(id) ON DELETE SET NULL,
        content     TEXT      NOT NULL,
        explanation TEXT,
        created_by  UUID      REFERENCES users(id) ON DELETE SET NULL,
        updated_by  UUID      REFERENCES users(id) ON DELETE SET NULL,
        created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
    );

    -- ============================================================
    -- 9. QUESTION OPTIONS - CÁC ĐÁP ÁN A/B/C/D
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
    -- 10. QUIZ SET QUESTIONS - LIÊN KẾT BỘ ĐỀ & CÂU HỎI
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
    -- 11. NOTIFICATIONS - THÔNG BÁO
    -- ============================================================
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
    -- 12. PASSWORD RESET OTPS - MÃ XÁC THỰC QUÊN MẬT KHẨU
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
    -- 15. SYSTEM LOGS - LỊCH SỬ HOẠT ĐỘNG HỆ THỐNG (AUDIT LOGS)
    -- ============================================================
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

    -- ============================================================
    -- 16. SYSTEM LOG FILTER OPTIONS - DANH MỤC BỘ LỌC LỊCH SỬ HỆ THỐNG
    -- ============================================================
    CREATE TABLE IF NOT EXISTS system_log_filter_options (
        id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        category      VARCHAR(30)  NOT NULL,
        code          VARCHAR(50)  NOT NULL,
        label         VARCHAR(150) NOT NULL,
        display_order INTEGER      NOT NULL DEFAULT 0,
        is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
        created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

        CONSTRAINT chk_system_log_filter_category CHECK (category IN ('MODULE', 'ACTION', 'ROLE', 'STATUS')),
        CONSTRAINT uq_system_log_filter_category_code UNIQUE (category, code)
    );

    -- ============================================================
    -- 17. INDEXES - TỐI ƯU TRUY VẤN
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

    CREATE INDEX IF NOT EXISTS idx_system_logs_created_at
        ON system_logs(created_at DESC);

    CREATE INDEX IF NOT EXISTS idx_system_logs_actor
        ON system_logs(actor_id, created_at DESC);

    CREATE INDEX IF NOT EXISTS idx_system_logs_module_action
        ON system_logs(module, action);

    CREATE INDEX IF NOT EXISTS idx_system_log_filter_options_cat
        ON system_log_filter_options(category, is_active, display_order);

    -- ============================================================
    -- 18. TRIGGER TỰ ĐỘNG CẬP NHẬT updated_at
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

    -- ============================================================
    -- 19. DỮ LIỆU KHỞI TẠO & CẬP NHẬT MẶC ĐỊNH
    -- ============================================================
    INSERT INTO system_log_filter_options (category, code, label, display_order)
    VALUES
        -- Phân hệ (MODULE)
        ('MODULE', 'AUTH', 'Xác thực (AUTH)', 1),
        ('MODULE', 'USER', 'Tài khoản (USER)', 2),
        ('MODULE', 'SUBJECT', 'Môn học (SUBJECT)', 3),
        ('MODULE', 'LESSON', 'Bài học (LESSON)', 4),
        ('MODULE', 'DOCUMENT', 'Tài liệu (DOCUMENT)', 5),
        ('MODULE', 'EXAM', 'Đề thi & Câu hỏi (EXAM)', 6),
        ('MODULE', 'NOTIFICATION', 'Thông báo (NOTIFICATION)', 7),

        -- Hành động (ACTION)
        ('ACTION', 'LOGIN', 'Đăng nhập', 1),
        ('ACTION', 'REGISTER', 'Đăng ký', 2),
        ('ACTION', 'RESET_PASSWORD', 'Đặt lại mật khẩu', 3),
        ('ACTION', 'CREATE', 'Thêm mới', 4),
        ('ACTION', 'UPDATE', 'Cập nhật', 5),
        ('ACTION', 'DELETE', 'Xóa', 6),
        ('ACTION', 'BULK_DELETE', 'Xóa hàng loạt', 7),
        ('ACTION', 'LOCK_USER', 'Khóa tài khoản', 8),
        ('ACTION', 'UNLOCK_USER', 'Mở khóa tài khoản', 9),
        ('ACTION', 'UPDATE_ROLE', 'Đổi vai trò', 10),
        ('ACTION', 'SEND_NOTIFICATION', 'Gửi thông báo', 11),

        -- Vai trò (ROLE)
        ('ROLE', 'ADMIN', 'Admin', 1),
        ('ROLE', 'LECTURER', 'Giảng viên', 2),
        ('ROLE', 'USER', 'Học viên', 3),
        ('ROLE', 'SYSTEM', 'Hệ thống', 4),

        -- Trạng thái (STATUS)
        ('STATUS', 'SUCCESS', 'Thành công', 1),
        ('STATUS', 'FAILED', 'Thất bại', 2)
    ON CONFLICT (category, code) DO NOTHING;

    -- Nâng tài khoản thành LECTURER (Giảng viên) nếu đã tồn tại
    UPDATE users SET role = 'LECTURER' WHERE email = 'huyleanh2409@gmail.com';


    select * from users;
    select * from subjects;
    select * from documents;
    select * from lessons;
	
    select * from user_lesson_progress;
    select * from user_settings;
	
    select * from quiz_sets;
    select * from questions;
    select * from question_options;
    select * from quiz_set_questions;
	
    select * from notifications;
	
    select * from password_reset_otps;
	
    select * from quiz_attempts;
    select * from quiz_answers;
	
    select * from system_logs;
    select * from system_log_filter_options;