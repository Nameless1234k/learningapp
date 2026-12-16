package com.learningapp.api.service

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.admin.AdminCreateUserRequest
import com.learningapp.api.dto.admin.AdminUserDTO
import com.learningapp.api.entity.User
import com.learningapp.api.repository.NotificationRepository
import com.learningapp.api.repository.PasswordResetOtpRepository
import com.learningapp.api.repository.QuizAnswerRepository
import com.learningapp.api.repository.QuizAttemptRepository
import com.learningapp.api.repository.UserLessonProgressRepository
import com.learningapp.api.repository.UserRepository
import com.learningapp.api.repository.UserSettingRepository
import com.learningapp.api.util.SecurityContextHelper
import com.learningapp.api.util.ValidationUtil
import org.springframework.security.crypto.password.PasswordEncoder
import org.springframework.stereotype.Service
import org.springframework.transaction.annotation.Transactional
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter
import java.util.UUID

/**
 * =========================================================================================
 * [TÊN FILE]: AdminUserService.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/service/AdminUserService.kt
 * [TẦNG KIẾN TRÚC]: Service (Nghiệp vụ Quản lý Tài khoản - MVC)
 * [MỤC ĐÍCH]:
 * - Quản lý danh sách, tìm kiếm, tạo tài khoản (USER/LECTURER), phân quyền, khóa/mở khóa và xóa tài khoản.
 * - Tái sử dụng ValidationUtil (Ponytail DRY) để kiểm tra Họ/Tên, Email @gmail.com, SĐT,
 *   Mật khẩu và Nhập lại mật khẩu (confirmPassword).
 * - Ghi nhận đầy đủ nhật ký thao tác vào SystemLogService.
 * =========================================================================================
 */
@Service
class AdminUserService(
    private val userRepository: UserRepository,
    private val quizAttemptRepository: QuizAttemptRepository,
    private val quizAnswerRepository: QuizAnswerRepository,
    private val userLessonProgressRepository: UserLessonProgressRepository,
    private val notificationRepository: NotificationRepository,
    private val userSettingRepository: UserSettingRepository,
    private val passwordResetOtpRepository: PasswordResetOtpRepository,
    private val passwordEncoder: PasswordEncoder,
    private val systemLogService: SystemLogService
) {
    private val dateFormatter = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")

    private fun roleRank(role: String): Int = when (role.trim().uppercase()) {
        "ADMIN" -> 0
        "LECTURER" -> 1
        else -> 2
    }

    private fun toDTO(user: User): AdminUserDTO {
        return AdminUserDTO(
            id = user.id!!,
            lastName = user.lastName,
            firstName = user.firstName,
            fullName = "${user.lastName} ${user.firstName}".trim(),
            email = user.email,
            phone = user.phone,
            role = user.role,
            isActive = user.isActive,
            createdAt = user.createdAt.format(dateFormatter)
        )
    }

    /**
     * Lấy danh sách tài khoản, có hỗ trợ tìm kiếm theo từ khóa (họ tên, email, sđt)
     * Sắp xếp: ADMIN đầu tiên -> LECTURER -> USER, cùng vai trò sắp xếp theo ngày tạo tăng dần
     */
    fun getUsers(keyword: String?): List<AdminUserDTO> {
        val users = if (keyword.isNullOrBlank()) {
            userRepository.findAll()
        } else {
            userRepository.searchUsers(keyword.trim())
        }
        val dtos = users.map { toDTO(it) }
        return dtos.sortedWith(
            compareBy<AdminUserDTO> { roleRank(it.role) }
                .thenBy { it.createdAt }
        )
    }

    /**
     * Admin tạo tài khoản mới (Giảng viên hoặc Học viên)
     */
    @Transactional
    fun createUser(request: AdminCreateUserRequest): AdminUserDTO {
        val trimmedEmail = request.email.trim()
        ValidationUtil.validateNames(request.firstName, request.lastName)
        ValidationUtil.validateEmail(trimmedEmail)
        ValidationUtil.validatePhone(request.phone)
        ValidationUtil.validatePassword(request.password)
        ValidationUtil.validateRequired("confirmPassword" to request.confirmPassword)
        ValidationUtil.validatePasswordMatch(request.password, request.confirmPassword)

        val normalizedRole = request.role.trim().uppercase()
        if (normalizedRole !in setOf("USER", "LECTURER")) {
            throw IllegalArgumentException("Vai trò chỉ được phép là USER hoặc LECTURER!")
        }

        if (userRepository.findByEmail(trimmedEmail) != null) {
            throw IllegalArgumentException("Email này đã được sử dụng!")
        }

        val newUser = User(
            firstName = request.firstName.trim(),
            lastName = request.lastName.trim(),
            email = trimmedEmail,
            phone = request.phone?.trim()?.ifEmpty { null },
            passwordHash = passwordEncoder.encode(request.password),
            isActive = true,
            role = normalizedRole
        )
        val saved = userRepository.save(newUser)
        systemLogService?.recordLog(
            module = "USER",
            action = "CREATE",
            description = "Tạo tài khoản mới (${saved.role}): ${saved.email}",
            targetType = "USER",
            targetId = saved.id,
            targetLabel = saved.email,
            metadata = """{"role":"${saved.role}"}"""
        )
        return toDTO(saved)
    }

    /**
     * Admin đổi vai trò tài khoản giữa USER và LECTURER (bảo vệ tài khoản ADMIN)
     */
    @Transactional
    fun updateUserRole(id: UUID, role: String): AdminUserDTO {
        val normalizedRole = role.trim().uppercase()
        if (normalizedRole !in setOf("USER", "LECTURER")) {
            throw IllegalArgumentException("Vai trò chỉ được phép chuyển đổi giữa USER và LECTURER!")
        }

        val user = userRepository.findById(id).orElseThrow {
            IllegalArgumentException("Không tìm thấy người dùng với ID: $id")
        }
        if (user.role.equals("ADMIN", ignoreCase = true)) {
            throw IllegalArgumentException("Không thể thay đổi vai trò của tài khoản Quản trị viên (ADMIN)!")
        }
        val currentActorId = SecurityContextHelper.getCurrentUserId()
        if (currentActorId != null && currentActorId == id) {
            throw IllegalArgumentException("Không thể tự thay đổi vai trò của chính mình!")
        }

        val oldRole = user.role
        user.role = normalizedRole
        user.updatedAt = LocalDateTime.now()
        val saved = userRepository.save(user)
        systemLogService?.recordLog(
            module = "USER",
            action = "UPDATE_ROLE",
            description = "Đổi vai trò tài khoản ${saved.email}: $oldRole -> $normalizedRole",
            targetType = "USER",
            targetId = saved.id,
            targetLabel = saved.email,
            metadata = """{"oldRole":"$oldRole","newRole":"$normalizedRole"}"""
        )
        return toDTO(saved)
    }

    /**
     * Cập nhật trạng thái Hoạt động / Khóa cho 1 tài khoản
     */
    @Transactional
    fun updateStatus(id: UUID, isActive: Boolean): AdminUserDTO {
        val user = userRepository.findById(id).orElseThrow {
            IllegalArgumentException("Không tìm thấy người dùng với ID: $id")
        }
        if (user.role.equals("ADMIN", ignoreCase = true)) {
            throw IllegalArgumentException("Không thể thay đổi trạng thái của tài khoản Quản trị viên (ADMIN)!")
        }
        user.isActive = isActive
        val saved = userRepository.save(user)
        val action = if (isActive) "UNLOCK_USER" else "LOCK_USER"
        val verb = if (isActive) "Kích hoạt" else "Khóa"
        systemLogService?.recordLog(
            module = "USER",
            action = action,
            description = "$verb tài khoản ${saved.email} (${saved.role})",
            targetType = "USER",
            targetId = saved.id,
            targetLabel = saved.email
        )
        return toDTO(saved)
    }

    /**
     * Cập nhật trạng thái cho nhiều tài khoản cùng lúc (loại trừ ADMIN)
     */
    @Transactional
    fun bulkUpdateStatus(ids: List<UUID>, isActive: Boolean): ApiResponse {
        val users = userRepository.findAllById(ids).filter { !it.role.equals("ADMIN", ignoreCase = true) }
        users.forEach { it.isActive = isActive }
        userRepository.saveAll(users)
        if (users.isNotEmpty()) {
            val action = if (isActive) "UNLOCK_USER" else "LOCK_USER"
            val verb = if (isActive) "Kích hoạt" else "Khóa"
            systemLogService?.recordLog(
                module = "USER",
                action = action,
                description = "$verb hàng loạt ${users.size} tài khoản",
                targetType = "USER",
                targetLabel = users.joinToString(", ") { it.email }.take(255),
                metadata = """{"count":${users.size}}"""
            )
        }
        return ApiResponse(true, "Đã cập nhật trạng thái cho ${users.size} tài khoản.")
    }

    /**
     * Xóa 1 tài khoản (bảo vệ tài khoản ADMIN)
     */
    @Transactional
    fun deleteUser(id: UUID): ApiResponse {
        val user = userRepository.findById(id).orElseThrow {
            IllegalArgumentException("Không tìm thấy người dùng với ID: $id")
        }
        if (user.role.equals("ADMIN", ignoreCase = true)) {
            throw IllegalArgumentException("Không thể xóa tài khoản Quản trị viên (ADMIN)!")
        }
        val deletedEmail = user.email
        val deletedRole = user.role
        deleteUserRelatedData(listOf(id))
        userRepository.deleteById(id)
        systemLogService?.recordLog(
            module = "USER",
            action = "DELETE",
            description = "Xóa tài khoản $deletedEmail ($deletedRole)",
            targetType = "USER",
            targetId = id,
            targetLabel = deletedEmail
        )
        return ApiResponse(true, "Đã xóa tài khoản thành công.")
    }

    /**
     * Xóa nhiều tài khoản cùng lúc (loại trừ ADMIN)
     */
    @Transactional
    fun bulkDelete(ids: List<UUID>): ApiResponse {
        val users = userRepository.findAllById(ids).filter { !it.role.equals("ADMIN", ignoreCase = true) }
        val userIds = users.mapNotNull { it.id }
        deleteUserRelatedData(userIds)
        userRepository.deleteAll(users)
        if (users.isNotEmpty()) {
            systemLogService?.recordLog(
                module = "USER",
                action = "BULK_DELETE",
                description = "Xóa hàng loạt ${users.size} tài khoản",
                targetType = "USER",
                targetLabel = users.joinToString(", ") { it.email }.take(255),
                metadata = """{"count":${users.size}}"""
            )
        }
        return ApiResponse(true, "Đã xóa thành công ${users.size} tài khoản.")
    }

    private fun deleteUserRelatedData(userIds: Collection<UUID>) {
        if (userIds.isEmpty()) return
        val attemptIds = quizAttemptRepository.findByUserIdIn(userIds).mapNotNull { it.id }
        if (attemptIds.isNotEmpty()) {
            quizAnswerRepository.deleteByAttemptIdIn(attemptIds)
        }
        quizAttemptRepository.deleteByUserIdIn(userIds)
        userLessonProgressRepository.deleteByUserIdIn(userIds)
        notificationRepository.deleteByUserIdIn(userIds)
        userSettingRepository.deleteByUserIdIn(userIds)
        passwordResetOtpRepository.deleteByUserIdIn(userIds)
    }
}
