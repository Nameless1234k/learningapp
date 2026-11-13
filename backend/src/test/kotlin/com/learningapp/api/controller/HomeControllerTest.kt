package com.learningapp.api.controller

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.home.HomeDashboardResponse
import com.learningapp.api.service.HomeService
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
class HomeControllerTest {

    @Mock
    private lateinit var homeService: HomeService

    @InjectMocks
    private lateinit var homeController: HomeController

    @Test
    @DisplayName("TC-CTRL-HOME-01: GET /api/home/dashboard trả về HTTP 200 khi thành công")
    fun testGetDashboard_Success() {
        val userId = UUID.randomUUID()
        val mockResponse = HomeDashboardResponse(
            greeting = "Xin chào, Huy!",
            userFullName = "Lê Anh Huy",
            userInitials = "LH",
            isNewUser = false,
            todaySession = null,
            recentLessons = emptyList()
        )

        `when`(homeService.getHomeDashboard(userId)).thenReturn(mockResponse)

        val result = homeController.getDashboard(userId)

        assertEquals(HttpStatus.OK, result.statusCode)
        assertEquals(mockResponse, result.body)
    }

    @Test
    @DisplayName("TC-CTRL-HOME-02: GET /api/home/dashboard trả về HTTP 400 khi có ngoại lệ")
    fun testGetDashboard_Error() {
        val userId = UUID.randomUUID()
        `when`(homeService.getHomeDashboard(userId)).thenThrow(IllegalArgumentException("Người dùng không tồn tại"))

        val result = homeController.getDashboard(userId)

        assertEquals(HttpStatus.BAD_REQUEST, result.statusCode)
        val body = result.body as ApiResponse
        assertFalse(body.success)
        assertEquals("Người dùng không tồn tại", body.message)
    }
}
