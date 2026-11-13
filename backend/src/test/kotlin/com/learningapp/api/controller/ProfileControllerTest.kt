package com.learningapp.api.controller

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.profile.*
import com.learningapp.api.service.ProfileService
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
class ProfileControllerTest {

    @Mock
    private lateinit var profileService: ProfileService

    @InjectMocks
    private lateinit var profileController: ProfileController

    private val testUserId = UUID.randomUUID()

    @Test
    @DisplayName("TC-CTRL-PROF-01: GET /api/user/profile trả về HTTP 200")
    fun testGetProfile_Success() {
        val mockProfile = UserProfileResponse(
            id = testUserId,
            firstName = "Huy",
            lastName = "Lê Anh",
            fullName = "Lê Anh Huy",
            email = "huy@gmail.com",
            phone = "0912345678",
            role = "USER"
        )
        `when`(profileService.getProfile(testUserId)).thenReturn(mockProfile)

        val response = profileController.getProfile(testUserId)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertEquals(mockProfile, response.body)
    }

    @Test
    @DisplayName("TC-CTRL-PROF-02: PUT /api/user/profile cập nhật thành công")
    fun testUpdateProfile_Success() {
        val request = UpdateProfileRequest(firstName = "Văn", lastName = "Nguyễn", phone = "0987654321")
        val updatedProfile = UserProfileResponse(
            id = testUserId,
            firstName = "Văn",
            lastName = "Nguyễn",
            fullName = "Nguyễn Văn",
            email = "user@gmail.com",
            phone = "0987654321",
            role = "USER"
        )
        `when`(profileService.updateProfile(testUserId, request)).thenReturn(updatedProfile)

        val response = profileController.updateProfile(testUserId, request)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertEquals(updatedProfile, response.body)
    }

    @Test
    @DisplayName("TC-CTRL-PROF-03: PUT /api/user/change-password đổi mật khẩu thành công")
    fun testChangePassword_Success() {
        val request = ChangePasswordRequest("oldPass123", "newPass123", "newPass123")
        val apiResponse = ApiResponse(true, "Đổi mật khẩu thành công!")
        `when`(profileService.changePassword(testUserId, request)).thenReturn(apiResponse)

        val response = profileController.changePassword(testUserId, request)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertEquals(apiResponse, response.body)
    }

    @Test
    @DisplayName("TC-CTRL-PROF-04: GET /api/user/settings và PUT /api/user/settings hoạt động chuẩn")
    fun testSettings_Success() {
        val settingsDTO = UserSettingsDTO(darkMode = true)
        `when`(profileService.getSettings(testUserId)).thenReturn(settingsDTO)
        `when`(profileService.updateSettings(testUserId, UpdateSettingsRequest(true))).thenReturn(settingsDTO)

        val getRes = profileController.getSettings(testUserId)
        assertEquals(HttpStatus.OK, getRes.statusCode)
        assertEquals(settingsDTO, getRes.body)

        val putRes = profileController.updateSettings(testUserId, UpdateSettingsRequest(true))
        assertEquals(HttpStatus.OK, putRes.statusCode)
        assertEquals(settingsDTO, putRes.body)
    }

    @Test
    @DisplayName("TC-CTRL-PROF-05: GET /api/user/statistics trả về HTTP 200")
    fun testGetStatistics_Success() {
        val mockStats = UserStatisticsResponse(hasData = false, totalQuestions = 0)
        `when`(profileService.getStatistics(testUserId)).thenReturn(mockStats)

        val response = profileController.getStatistics(testUserId)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertEquals(mockStats, response.body)
    }
}
