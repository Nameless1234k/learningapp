package com.learningapp.api.controller

import com.learningapp.api.constant.ApiEndpoints
import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.profile.*
import com.learningapp.api.service.ProfileService
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*
import java.util.UUID

@RestController
@RequestMapping(ApiEndpoints.UserProfile.BASE)
@CrossOrigin(origins = ["*"])
class ProfileController(
    private val profileService: ProfileService
) {

    /**
     * Lấy thông tin cá nhân: GET /api/user/profile?userId={id}
     */
    @GetMapping(ApiEndpoints.UserProfile.PROFILE)
    fun getProfile(@RequestParam userId: UUID) =
        ResponseEntity.ok(profileService.getProfile(userId))

    @PutMapping(ApiEndpoints.UserProfile.PROFILE)
    fun updateProfile(
        @RequestParam userId: UUID,
        @RequestBody request: UpdateProfileRequest
    ) = ResponseEntity.ok(profileService.updateProfile(userId, request))

    @PutMapping(ApiEndpoints.UserProfile.CHANGE_PASSWORD)
    fun changePassword(
        @RequestParam userId: UUID,
        @RequestBody request: ChangePasswordRequest
    ) = ResponseEntity.ok(profileService.changePassword(userId, request))

    @GetMapping(ApiEndpoints.UserProfile.SETTINGS)
    fun getSettings(@RequestParam userId: UUID) =
        ResponseEntity.ok(profileService.getSettings(userId))

    @PutMapping(ApiEndpoints.UserProfile.SETTINGS)
    fun updateSettings(
        @RequestParam userId: UUID,
        @RequestBody request: UpdateSettingsRequest
    ) = ResponseEntity.ok(profileService.updateSettings(userId, request))

    @GetMapping(ApiEndpoints.UserProfile.STATISTICS)
    fun getStatistics(@RequestParam userId: UUID) =
        ResponseEntity.ok(profileService.getStatistics(userId))
}
