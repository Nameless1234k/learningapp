package com.learningapp.api.controller

import com.learningapp.api.dto.admin.SystemLogDTO
import com.learningapp.api.dto.admin.SystemLogFilterOptionDTO
import com.learningapp.api.dto.admin.SystemLogFiltersResponse
import com.learningapp.api.dto.admin.SystemLogPageResponse
import com.learningapp.api.service.SystemLogService
import org.junit.jupiter.api.Assertions.assertEquals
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
class AdminSystemLogControllerTest {

    @Mock
    private lateinit var systemLogService: SystemLogService

    @InjectMocks
    private lateinit var controller: AdminSystemLogController

    @Test
    @DisplayName("TC-LOG-CTRL-01: GET /api/admin/system-logs trả về danh sách phân trang HTTP 200")
    fun testGetLogs() {
        val dto = SystemLogDTO(
            id = UUID.randomUUID(),
            actorId = UUID.randomUUID(),
            actorEmail = "admin@gmail.com",
            actorName = "Admin",
            actorRole = "ADMIN",
            module = "USER",
            action = "CREATE",
            targetType = "USER",
            targetId = UUID.randomUUID(),
            targetLabel = "gv@gmail.com",
            description = "Tạo tài khoản Giảng viên",
            metadata = null,
            ipAddress = "127.0.0.1",
            status = "SUCCESS",
            createdAt = "2026-12-16 12:00:00"
        )
        val pageResp = SystemLogPageResponse(listOf(dto), 0, 20, 1, 1)
        `when`(systemLogService.getLogs("gv", "USER", "CREATE", "ADMIN", "SUCCESS", null, null, 0, 20))
            .thenReturn(pageResp)

        val response = controller.getLogs("gv", "USER", "CREATE", "ADMIN", "SUCCESS", null, null, 0, 20)
        assertEquals(HttpStatus.OK, response.statusCode)
        assertEquals(1, response.body!!.items.size)
        assertEquals("gv@gmail.com", response.body!!.items[0].targetLabel)
    }

    @Test
    @DisplayName("TC-LOG-CTRL-02: GET /api/admin/system-logs/filters trả về bộ lọc HTTP 200")
    fun testGetFilters() {
        val filters = SystemLogFiltersResponse(
            modules = listOf(SystemLogFilterOptionDTO("ALL", "Tất cả")),
            actions = emptyList(),
            roles = emptyList(),
            statuses = emptyList()
        )
        `when`(systemLogService.getFilterOptions()).thenReturn(filters)

        val response = controller.getFilters()
        assertEquals(HttpStatus.OK, response.statusCode)
        assertEquals(1, response.body!!.modules.size)
    }
}
