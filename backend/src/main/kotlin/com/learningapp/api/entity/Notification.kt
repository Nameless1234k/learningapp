package com.learningapp.api.entity

import jakarta.persistence.*
import java.time.LocalDateTime
import java.util.UUID

/**
 * =========================================================================================
 * [TÊN FILE]: Notification.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/entity/
 * [TẦNG KIẾN TRÚC]: Entity (Thực thể ánh xạ Cơ sở dữ liệu)
 * [BẢNG TƯƠNG ỨNG]: 'notifications' trong PostgreSQL
 *
 * [CHỨC NĂNG CHÍNH]:
 * - Lưu trữ thông tin thông báo gửi tới người dùng.
 * - type: Phân loại thông báo (streak, reminder, system, quiz_result, new_document).
 * - title: Tiêu đề ngắn gọn của thông báo.
 * - body: Nội dung chi tiết (nếu có).
 * - is_read: Trạng thái đã xem hay chưa (dùng để hiển thị chấm vàng trên chuông thông báo).
 * - created_at: Mốc thời gian tạo, dùng để tính toán thời gian hiển thị (now - created_at) khi người dùng bấm chuông.
 * =========================================================================================
 */
@Entity
@Table(name = "notifications")
data class Notification(
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    val id: UUID? = null,

    @Column(name = "user_id", nullable = false)
    var userId: UUID,

    @Column(name = "type", nullable = false, length = 40)
    var type: String,

    @Column(name = "title", nullable = false, length = 255)
    var title: String,

    @Column(name = "body", columnDefinition = "TEXT")
    var body: String? = null,

    @Column(name = "is_read", nullable = false)
    var isRead: Boolean = false,

    @Column(name = "created_at", nullable = false)
    var createdAt: LocalDateTime = LocalDateTime.now()
)
