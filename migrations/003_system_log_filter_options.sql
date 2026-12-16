-- Migration 003: Tạo bảng cấu hình danh mục bộ lọc Lịch sử hệ thống trong Database
-- Cho phép thêm/sửa/ẩn Phân hệ (MODULE), Hành động (ACTION), Vai trò (ROLE), Trạng thái (STATUS)
-- trực tiếp trong PostgreSQL mà không cần sửa code Backend.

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

CREATE INDEX IF NOT EXISTS idx_system_log_filter_options_cat
    ON system_log_filter_options(category, is_active, display_order);

-- Seed dữ liệu chuẩn ban đầu (idempotent - chạy lại nhiều lần không lỗi/không trùng)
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
