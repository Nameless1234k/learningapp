package com.learningapp.api.dto.notification

import java.time.LocalDateTime
import java.util.UUID

/**
 * =========================================================================================
 * [TÊN FILE]: NotificationDTOs.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/dto/notification/
 * [TẦNG KIẾN TRÚC]: Data Transfer Object (DTO)
 * [MỤC ĐÍCH]: Định nghĩa cấu trúc dữ liệu trao đổi giữa Backend API và Frontend Mobile.
 * =========================================================================================
 */

/**
 * Dữ liệu một thông báo trả về cho người dùng
 */
data class NotificationResponse(
    val id: UUID,
    val userId: UUID,
    val type: String,
    val title: String,
    val body: String?,
    val isRead: Boolean,
    val createdAt: LocalDateTime
)

/**
 * Dữ liệu kiểm tra thông báo chưa đọc phục vụ hiển thị chấm vàng trên chuông
 */
data class UnreadCountResponse(
    val unreadCount: Long,
    val hasUnread: Boolean
)
