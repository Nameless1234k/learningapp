package com.learningapp.api.controller

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.notification.NotificationResponse
import com.learningapp.api.dto.notification.UnreadCountResponse
import com.learningapp.api.service.NotificationService
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.extension.ExtendWith
import org.mockito.InjectMocks
import org.mockito.Mock
import org.mockito.Mockito.`when`
import org.mockito.junit.jupiter.MockitoExtension
import org.springframework.http.HttpStatus
import java.time.LocalDateTime
import java.util.*

@ExtendWith(MockitoExtension::class)
class NotificationControllerTest {

    @Mock
    private lateinit var notificationService: NotificationService

    @InjectMocks
    private lateinit var notificationController: NotificationController

    @Test
    @DisplayName("TC-NOTIF-CTRL-01: GET /api/notifications trả về 200 và danh sách thông báo")
    fun testGetNotifications_Success() {
        val userId = UUID.randomUUID()
        val mockList = listOf(
            NotificationResponse(
                id = UUID.randomUUID(),
                userId = userId,
                type = "reminder",
                title = "Thông báo 1",
                body = "Chi tiết 1",
                isRead = false,
                createdAt = LocalDateTime.now()
            )
        )

        `when`(notificationService.getNotifications(userId, 30)).thenReturn(mockList)

        val response = notificationController.getNotifications(userId, 30)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertEquals(mockList, response.body)
    }

    @Test
    @DisplayName("TC-NOTIF-CTRL-02: GET /api/notifications/unread-count trả về 200 và thông tin chưa đọc")
    fun testGetUnreadCount_Success() {
        val userId = UUID.randomUUID()
        val mockCount = UnreadCountResponse(unreadCount = 2, hasUnread = true)

        `when`(notificationService.getUnreadCount(userId)).thenReturn(mockCount)

        val response = notificationController.getUnreadCount(userId)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertEquals(mockCount, response.body)
    }

    @Test
    @DisplayName("TC-NOTIF-CTRL-03: PUT /api/notifications/mark-read trả về 200 khi đánh dấu thành công")
    fun testMarkAllAsRead_Success() {
        val userId = UUID.randomUUID()

        `when`(notificationService.markAllAsRead(userId)).thenReturn(3)

        val response = notificationController.markAllAsRead(userId)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertTrue(response.body?.success == true)
    }
}
