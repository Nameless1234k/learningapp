package com.learningapp.api.service

import com.learningapp.api.entity.Notification
import com.learningapp.api.repository.NotificationRepository
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.extension.ExtendWith
import org.mockito.InjectMocks
import org.mockito.Mock
import org.mockito.Mockito.*
import org.mockito.junit.jupiter.MockitoExtension
import org.springframework.data.domain.PageRequest
import java.time.LocalDateTime
import java.util.*

@ExtendWith(MockitoExtension::class)
class NotificationServiceTest {

    @Mock
    private lateinit var notificationRepository: NotificationRepository

    @Mock
    private lateinit var systemLogService: SystemLogService

    @InjectMocks
    private lateinit var notificationService: NotificationService

    @Test
    @DisplayName("TC-NOTIF-SRV-01: Lấy danh sách thông báo thành công và giới hạn số lượng")
    fun testGetNotifications_Success() {
        val userId = UUID.randomUUID()
        val notif1 = Notification(
            id = UUID.randomUUID(),
            userId = userId,
            type = "reminder",
            title = "Bạn có bài tập mới",
            body = "Hãy hoàn thành bài tập trước 22:00",
            isRead = false,
            createdAt = LocalDateTime.now().minusHours(1)
        )
        val notif2 = Notification(
            id = UUID.randomUUID(),
            userId = userId,
            type = "system",
            title = "Chào mừng bạn đến với ứng dụng",
            body = null,
            isRead = true,
            createdAt = LocalDateTime.now().minusDays(1)
        )

        `when`(notificationRepository.findByUserIdOrderByCreatedAtDesc(userId, PageRequest.of(0, 30)))
            .thenReturn(listOf(notif1, notif2))

        val result = notificationService.getNotifications(userId, 30)

        assertEquals(2, result.size)
        assertEquals(notif1.title, result[0].title)
        assertFalse(result[0].isRead)
        assertEquals(notif2.title, result[1].title)
        assertTrue(result[1].isRead)
    }

    @Test
    @DisplayName("TC-NOTIF-SRV-02: Kiểm tra số lượng chưa đọc trả về hasUnread = true khi count > 0")
    fun testGetUnreadCount_HasUnread() {
        val userId = UUID.randomUUID()
        `when`(notificationRepository.countByUserIdAndIsReadFalse(userId)).thenReturn(3L)

        val result = notificationService.getUnreadCount(userId)

        assertEquals(3L, result.unreadCount)
        assertTrue(result.hasUnread)
    }

    @Test
    @DisplayName("TC-NOTIF-SRV-03: Kiểm tra số lượng chưa đọc trả về hasUnread = false khi count = 0")
    fun testGetUnreadCount_NoUnread() {
        val userId = UUID.randomUUID()
        `when`(notificationRepository.countByUserIdAndIsReadFalse(userId)).thenReturn(0L)

        val result = notificationService.getUnreadCount(userId)

        assertEquals(0L, result.unreadCount)
        assertFalse(result.hasUnread)
    }

    @Test
    @DisplayName("TC-NOTIF-SRV-04: Đánh dấu tất cả là đã đọc cập nhật đúng số lượng")
    fun testMarkAllAsRead_Success() {
        val userId = UUID.randomUUID()
        `when`(notificationRepository.markAllAsReadByUserId(userId)).thenReturn(5)

        val count = notificationService.markAllAsRead(userId)

        assertEquals(5, count)
        verify(notificationRepository, times(1)).markAllAsReadByUserId(userId)
    }

    @Test
    @DisplayName("TC-NOTIF-SRV-05: Gửi thông báo thành công cho nhiều người dùng")
    fun testSendNotificationToUsers_Success() {
        val u1 = UUID.randomUUID()
        val u2 = UUID.randomUUID()
        val userIds = listOf(u1, u2)

        val count = notificationService.sendNotificationToUsers(
            userIds = userIds,
            type = "reminder",
            title = "Thông báo bài mới",
            body = "Nội dung bài mới"
        )

        assertEquals(2, count)
        verify(notificationRepository, times(1)).saveAll(anyList())
    }

    @Test
    @DisplayName("TC-NOTIF-SRV-06: Gửi thông báo với danh sách người dùng rỗng trả về 0")
    fun testSendNotificationToUsers_Empty() {
        val count = notificationService.sendNotificationToUsers(
            userIds = emptyList(),
            type = "system",
            title = "Tiêu đề",
            body = null
        )

        assertEquals(0, count)
        verify(notificationRepository, never()).saveAll(anyList())
    }

    @Test
    @DisplayName("TC-NOTIF-SRV-07: getNotificationTypes đọc động từ check constraint thành công")
    fun testGetNotificationTypes_FromConstraint() {
        val constraintDef = "CHECK (((type)::text = ANY ((ARRAY['reminder'::character varying, 'system'::character varying, 'other'::character varying])::text[])))"
        `when`(notificationRepository.findCheckConstraintDefinition()).thenReturn(constraintDef)

        val types = notificationService.getNotificationTypes()

        assertEquals(3, types.size)
        assertEquals("reminder", types[0].value)
        assertEquals("system", types[1].value)
        assertEquals("other", types[2].value)
    }
}
