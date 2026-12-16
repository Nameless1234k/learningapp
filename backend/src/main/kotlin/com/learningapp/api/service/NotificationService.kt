package com.learningapp.api.service

import com.learningapp.api.dto.notification.NotificationResponse
import com.learningapp.api.dto.notification.UnreadCountResponse
import com.learningapp.api.repository.NotificationRepository
import org.springframework.data.domain.PageRequest
import org.springframework.stereotype.Service
import org.springframework.transaction.annotation.Transactional
import java.util.UUID

/**
 * =========================================================================================
 * [TÊN FILE]: NotificationService.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/service/
 * [TẦNG KIẾN TRÚC]: Service (Tầng xử lý logic nghiệp vụ)
 * =========================================================================================
 */
@Service
class NotificationService(
    private val notificationRepository: NotificationRepository,
    private val systemLogService: SystemLogService
) {

    /**
     * Lấy danh sách thông báo của người dùng với giới hạn số lượng (mặc định 30).
     */
    fun getNotifications(userId: UUID, limit: Int = 30): List<NotificationResponse> {
        val safeLimit = if (limit in 1..100) limit else 30
        val pageable = PageRequest.of(0, safeLimit)
        return notificationRepository.findByUserIdOrderByCreatedAtDesc(userId, pageable).map {
            NotificationResponse(
                id = it.id!!,
                userId = it.userId,
                type = it.type,
                title = it.title,
                body = it.body,
                isRead = it.isRead,
                createdAt = it.createdAt
            )
        }
    }

    /**
     * Lấy số lượng thông báo chưa đọc và cờ hasUnread để hiển thị chấm vàng trên chuông.
     */
    fun getUnreadCount(userId: UUID): UnreadCountResponse {
        val count = notificationRepository.countByUserIdAndIsReadFalse(userId)
        return UnreadCountResponse(
            unreadCount = count,
            hasUnread = count > 0
        )
    }

    /**
     * Đánh dấu toàn bộ thông báo của người dùng thành đã đọc khi người dùng bấm vào chuông xem thông báo.
     */
    @Transactional
    fun markAllAsRead(userId: UUID): Int {
        return notificationRepository.markAllAsReadByUserId(userId)
    }

    companion object {
        private val LABEL_MAP = mapOf(
            "system" to "Hệ thống (system)",
            "reminder" to "Nhắc nhở học tập (reminder)",
            "other" to "Khác (other)",
            "new_document" to "Tài liệu mới (new_document)",
            "streak" to "Chuỗi ngày học (streak)",
            "quiz_result" to "Kết quả thi/luyện tập (quiz_result)"
        )
    }

    /**
     * Lấy danh sách các loại thông báo chuẩn đọc động từ ràng buộc CHECK trong database PostgreSQL.
     */
    fun getNotificationTypes(): List<com.learningapp.api.dto.notification.NotificationTypeDTO> {
        val typesFromDb = mutableListOf<String>()
        try {
            val constraintDef = notificationRepository.findCheckConstraintDefinition()
            if (!constraintDef.isNullOrBlank()) {
                val regex = Regex("'([a-zA-Z0-9_-]+)'")
                val matches = regex.findAll(constraintDef)
                for (match in matches) {
                    val typeValue = match.groupValues[1]
                    if (!typesFromDb.contains(typeValue)) {
                        typesFromDb.add(typeValue)
                    }
                }
            }
        } catch (e: Exception) {
            // Trường hợp chạy test H2 hoặc lỗi kết nối, fallback danh sách mặc định
        }

        val effectiveTypes = if (typesFromDb.isNotEmpty()) {
            typesFromDb
        } else {
            listOf("reminder", "system", "other")
        }

        return effectiveTypes.map { type ->
            val label = LABEL_MAP[type] ?: "${type.replaceFirstChar { it.uppercase() }} ($type)"
            com.learningapp.api.dto.notification.NotificationTypeDTO(value = type, label = label)
        }
    }

    /**
     * Gửi thông báo hàng loạt đến danh sách người dùng được chọn.
     */
    @Transactional
    fun sendNotificationToUsers(
        userIds: List<UUID>,
        type: String,
        title: String,
        body: String?
    ): Int {
        if (userIds.isEmpty()) return 0
        val allowedTypes = getNotificationTypes().map { it.value }.toSet()
        val normalizedType = type.trim().lowercase()
        val safeType = if (allowedTypes.contains(normalizedType)) normalizedType else (allowedTypes.firstOrNull() ?: "system")
        val safeTitle = title.trim()
        val safeBody = body?.trim()?.ifEmpty { null }
        val now = java.time.LocalDateTime.now()

        val notifications = userIds.distinct().map { userId ->
            com.learningapp.api.entity.Notification(
                userId = userId,
                type = safeType,
                title = safeTitle,
                body = safeBody,
                isRead = false,
                createdAt = now
            )
        }
        notificationRepository.saveAll(notifications)
        systemLogService?.recordLog(
            module = "NOTIFICATION",
            action = "SEND_NOTIFICATION",
            description = "Gửi thông báo [$safeType] \"$safeTitle\" tới ${notifications.size} tài khoản",
            targetType = "NOTIFICATION",
            targetLabel = safeTitle,
            metadata = """{"type":"$safeType","count":${notifications.size}}"""
        )
        return notifications.size
    }
}
