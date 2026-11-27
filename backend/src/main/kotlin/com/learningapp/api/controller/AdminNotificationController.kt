package com.learningapp.api.controller

import com.learningapp.api.constant.ApiEndpoints
import com.learningapp.api.dto.notification.SendNotificationRequest
import com.learningapp.api.dto.notification.SendNotificationResponse
import com.learningapp.api.service.NotificationService
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*

/**
 * =========================================================================================
 * [TÊN FILE]: AdminNotificationController.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/controller/
 * [TẦNG KIẾN TRÚC]: Controller (REST API Controller cho Quản trị viên)
 * [CHỨC NĂNG]: Cung cấp API gửi thông báo từ Admin tới các tài khoản người dùng được chọn.
 * =========================================================================================
 */
@RestController
@RequestMapping(ApiEndpoints.Admin.NOTIFICATIONS)
@CrossOrigin(origins = ["*"])
class AdminNotificationController(
    private val notificationService: NotificationService
) {

    /**
     * GET /api/admin/notifications/types
     * Lấy danh sách các loại thông báo hợp lệ theo ràng buộc CHECK trong database
     */
    @GetMapping("/types")
    fun getNotificationTypes(): ResponseEntity<List<com.learningapp.api.dto.notification.NotificationTypeDTO>> {
        return ResponseEntity.ok(notificationService.getNotificationTypes())
    }

    /**
     * POST /api/admin/notifications/send
     * Gửi thông báo tới danh sách người dùng được chọn
     */
    @PostMapping("/send")
    fun sendNotification(
        @RequestBody request: SendNotificationRequest
    ): ResponseEntity<SendNotificationResponse> {
        val count = notificationService.sendNotificationToUsers(
            userIds = request.userIds,
            type = request.type,
            title = request.title,
            body = request.body
        )
        return ResponseEntity.ok(
            SendNotificationResponse(
                success = true,
                message = "Đã gửi thông báo thành công đến $count tài khoản!",
                count = count
            )
        )
    }
}
