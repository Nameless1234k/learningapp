package com.learningapp.api.service

import com.learningapp.api.entity.SystemLog
import com.learningapp.api.entity.SystemLogFilterOption
import com.learningapp.api.entity.User
import com.learningapp.api.repository.SystemLogFilterOptionRepository
import com.learningapp.api.repository.SystemLogRepository
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.extension.ExtendWith
import org.mockito.ArgumentMatchers.any
import org.mockito.InjectMocks
import org.mockito.Mock
import org.mockito.Mockito
import org.mockito.Mockito.`when`
import org.mockito.Mockito.verify
import org.mockito.junit.jupiter.MockitoExtension
import org.springframework.data.domain.PageImpl
import org.springframework.data.domain.Pageable
import org.springframework.data.jpa.domain.Specification
import java.time.LocalDateTime
import java.util.UUID

@ExtendWith(MockitoExtension::class)
class SystemLogServiceTest {

    @Mock
    private lateinit var systemLogRepository: SystemLogRepository

    @Mock
    private lateinit var systemLogFilterOptionRepository: SystemLogFilterOptionRepository

    @InjectMocks
    private lateinit var systemLogService: SystemLogService

    @Test
    @DisplayName("TC-LOG-01: recordLog chuẩn hóa dữ liệu và cắt ngắn an toàn theo giới hạn DB")
    fun testRecordLog_NormalizesAndTruncates() {
        val actor = User(
            id = UUID.randomUUID(),
            lastName = "Giang",
            firstName = "Vien",
            email = "gv@gmail.com",
            passwordHash = "h",
            role = "lecturer"
        )
        `when`(systemLogRepository.save(any(SystemLog::class.java))).thenAnswer {
            val l = it.arguments[0] as SystemLog
            l.copy(id = UUID.randomUUID())
        }

        val longLabel = "X".repeat(300)
        val saved = systemLogService.recordLog(
            module = " subject ",
            action = " create ",
            description = "Thêm môn học mới",
            targetType = "subject",
            targetLabel = longLabel,
            status = "failed",
            actorOverride = actor
        )

        assertEquals(actor.id, saved.actorId)
        assertEquals("gv@gmail.com", saved.actorEmail)
        assertEquals("Giang Vien", saved.actorName)
        assertEquals("LECTURER", saved.actorRole)
        assertEquals("SUBJECT", saved.module)
        assertEquals("CREATE", saved.action)
        assertEquals("SUBJECT", saved.targetType)
        assertEquals(255, saved.targetLabel?.length)
        assertEquals("FAILED", saved.status)
    }

    @Test
    @DisplayName("TC-LOG-02: getLogs trả về kết quả phân trang đúng và báo lỗi khi sai định dạng ngày")
    fun testGetLogs_PaginationAndDateValidation() {
        val sampleLog = SystemLog(
            id = UUID.randomUUID(),
            actorId = UUID.randomUUID(),
            actorEmail = "admin@gmail.com",
            actorName = "Admin System",
            actorRole = "ADMIN",
            module = "USER",
            action = "LOCK_USER",
            description = "Khóa tài khoản user@gmail.com",
            status = "SUCCESS",
            createdAt = LocalDateTime.now()
        )
        `when`(systemLogRepository.findAll(anySpec(), anyPageable()))
            .thenReturn(PageImpl(listOf(sampleLog)))

        val page = systemLogService.getLogs(page = -1, size = 500, module = "USER")
        assertEquals(1, page.items.size)
        assertEquals("LOCK_USER", page.items[0].action)
        verify(systemLogRepository).findAll(anySpec(), anyPageable())

        val ex = assertThrows(IllegalArgumentException::class.java) {
            systemLogService.getLogs(fromDate = "16-12-2026")
        }
        assertTrue(ex.message!!.contains("Định dạng ngày bắt đầu không hợp lệ"))
    }

    private fun anySpec(): Specification<SystemLog> {
        Mockito.any<Specification<SystemLog>>()
        return Specification { _, _, _ -> null }
    }

    private fun anyPageable(): Pageable {
        Mockito.any<Pageable>()
        return Pageable.unpaged()
    }

    @Test
    @DisplayName("TC-LOG-03: getFilterOptions đọc danh mục từ Database theo từng nhóm và thêm mục ALL đầu danh sách")
    fun testGetFilterOptions() {
        `when`(systemLogFilterOptionRepository.findByIsActiveTrueOrderByDisplayOrderAscCreatedAtAsc())
            .thenReturn(
                listOf(
                    SystemLogFilterOption(category = "MODULE", code = "SUBJECT", label = "Môn học (SUBJECT)", displayOrder = 1),
                    SystemLogFilterOption(category = "MODULE", code = "REPORT", label = "Báo cáo (REPORT)", displayOrder = 2),
                    SystemLogFilterOption(category = "ACTION", code = "UPDATE_ROLE", label = "Đổi vai trò", displayOrder = 1),
                    SystemLogFilterOption(category = "ROLE", code = "LECTURER", label = "Giảng viên", displayOrder = 1),
                    SystemLogFilterOption(category = "STATUS", code = "FAILED", label = "Thất bại", displayOrder = 1)
                )
            )

        val filters = systemLogService.getFilterOptions()
        assertEquals("ALL", filters.modules.first().value)
        assertEquals(3, filters.modules.size)
        assertEquals("REPORT", filters.modules[2].value)
        assertEquals("Báo cáo (REPORT)", filters.modules[2].label)
        assertTrue(filters.actions.any { it.value == "UPDATE_ROLE" })
        assertTrue(filters.roles.any { it.value == "LECTURER" })
        assertTrue(filters.statuses.any { it.value == "FAILED" })
        verify(systemLogFilterOptionRepository).findByIsActiveTrueOrderByDisplayOrderAscCreatedAtAsc()
    }
}
