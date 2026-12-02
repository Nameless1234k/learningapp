package com.learningapp.api.controller

import com.learningapp.api.dto.notification.SendNotificationRequest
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
import java.util.UUID

@ExtendWith(MockitoExtension::class)
class AdminNotificationControllerTest {

    @Mock
    private lateinit var notificationService: NotificationService

    @InjectMocks
    private lateinit var adminNotificationController: AdminNotificationController

    @Test
    @DisplayName("TC-ADMIN-NOTIF-01: POST /api/admin/notifications/send trả về 200 và kết quả thành công")
    fun testSendNotification_Success() {
        val userIds = listOf(UUID.randomUUID(), UUID.randomUUID())
        val request = SendNotificationRequest(
            userIds = userIds,
            type = "system",
            title = "Bảo trì hệ thống",
            body = "Hệ thống sẽ bảo trì lúc 0h"
        )

        `when`(notificationService.sendNotificationToUsers(userIds, "system", "Bảo trì hệ thống", "Hệ thống sẽ bảo trì lúc 0h"))
            .thenReturn(2)

        val response = adminNotificationController.sendNotification(request)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertTrue(response.body?.success == true)
        assertEquals(2, response.body?.count)
        assertTrue(response.body?.message?.contains("2") == true)
    }
}
