package com.learningapp.api.controller

import com.learningapp.api.constant.ApiEndpoints
import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.service.NotificationService
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*
import java.util.UUID

/**
 * =========================================================================================
 * [TÊN FILE]: NotificationController.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/controller/
 * [TẦNG KIẾN TRÚC]: Controller (REST API Controller)
 * =========================================================================================
 */
@RestController
@RequestMapping(ApiEndpoints.Notifications.BASE)
@CrossOrigin(origins = ["*"])
class NotificationController(
    private val notificationService: NotificationService
) {

    /**
     * Lấy danh sách thông báo: GET /api/notifications?userId={id}&limit=30
     */
    @GetMapping
    fun getNotifications(
        @RequestParam userId: UUID,
        @RequestParam(defaultValue = "30") limit: Int
    ) = ResponseEntity.ok(notificationService.getNotifications(userId, limit))

    @GetMapping(ApiEndpoints.Notifications.UNREAD_COUNT)
    fun getUnreadCount(@RequestParam userId: UUID) =
        ResponseEntity.ok(notificationService.getUnreadCount(userId))

    @PutMapping(ApiEndpoints.Notifications.MARK_READ)
    fun markAllAsRead(@RequestParam userId: UUID) =
        ResponseEntity.ok(ApiResponse(true, "Đã cập nhật ${notificationService.markAllAsRead(userId)} thông báo thành đã đọc"))
}
