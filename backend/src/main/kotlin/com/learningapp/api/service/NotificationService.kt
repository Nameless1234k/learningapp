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
    private val notificationRepository: NotificationRepository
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
}
