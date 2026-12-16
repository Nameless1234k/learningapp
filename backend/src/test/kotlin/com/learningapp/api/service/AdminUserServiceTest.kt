package com.learningapp.api.service

import com.learningapp.api.dto.admin.AdminCreateUserRequest
import com.learningapp.api.entity.QuizAttempt
import com.learningapp.api.entity.User
import com.learningapp.api.repository.NotificationRepository
import com.learningapp.api.repository.PasswordResetOtpRepository
import com.learningapp.api.repository.QuizAnswerRepository
import com.learningapp.api.repository.QuizAttemptRepository
import com.learningapp.api.repository.UserLessonProgressRepository
import com.learningapp.api.repository.UserRepository
import com.learningapp.api.repository.UserSettingRepository
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.extension.ExtendWith
import org.mockito.ArgumentMatchers.any
import org.mockito.InjectMocks
import org.mockito.Mock
import org.mockito.Mockito.*
import org.mockito.junit.jupiter.MockitoExtension
import org.springframework.security.crypto.password.PasswordEncoder
import java.time.LocalDateTime
import java.util.*

@ExtendWith(MockitoExtension::class)
class AdminUserServiceTest {

    @Mock
    private lateinit var userRepository: UserRepository

    @Mock
    private lateinit var quizAttemptRepository: QuizAttemptRepository

    @Mock
    private lateinit var quizAnswerRepository: QuizAnswerRepository

    @Mock
    private lateinit var userLessonProgressRepository: UserLessonProgressRepository

    @Mock
    private lateinit var notificationRepository: NotificationRepository

    @Mock
    private lateinit var userSettingRepository: UserSettingRepository

    @Mock
    private lateinit var passwordResetOtpRepository: PasswordResetOtpRepository

    @Mock
    private lateinit var passwordEncoder: PasswordEncoder

    @Mock
    private lateinit var systemLogService: SystemLogService

    @InjectMocks
    private lateinit var adminUserService: AdminUserService

    @Test
    @DisplayName("TC-ADMIN-USER-01: getUsers luôn sắp xếp tài khoản ADMIN lên đầu và các User theo createdAt tăng dần")
    fun testGetUsers_Sorting() {
        val user1 = User(
            id = UUID.randomUUID(),
            lastName = "Nguyen",
            firstName = "A",
            email = "a@gmail.com",
            passwordHash = "hash",
            role = "USER",
            createdAt = LocalDateTime.now().minusDays(5)
        )
        val user2 = User(
            id = UUID.randomUUID(),
            lastName = "Tran",
            firstName = "B",
            email = "b@gmail.com",
            passwordHash = "hash",
            role = "USER",
            createdAt = LocalDateTime.now().minusDays(10) // Tạo sớm nhất
        )
        val admin = User(
            id = UUID.randomUUID(),
            lastName = "Admin",
            firstName = "Master",
            email = "admin@gmail.com",
            passwordHash = "hash",
            role = "ADMIN",
            createdAt = LocalDateTime.now().minusDays(1)
        )

        `when`(userRepository.findAll()).thenReturn(listOf(user1, admin, user2))

        val result = adminUserService.getUsers(null)

        assertEquals(3, result.size)
        // Vị trí 0 phải là ADMIN
        assertEquals("ADMIN", result[0].role)
        assertEquals("Admin Master", result[0].fullName)

        // Vị trí 1 phải là user2 (tạo cách đây 10 ngày < 5 ngày)
        assertEquals("Tran B", result[1].fullName)

        // Vị trí 2 phải là user1
        assertEquals("Nguyen A", result[2].fullName)
    }

    @Test
    @DisplayName("TC-ADMIN-USER-02: updateStatus ném ngoại lệ khi cố tình khóa tài khoản ADMIN")
    fun testUpdateStatus_ProtectAdmin() {
        val adminId = UUID.randomUUID()
        val admin = User(
            id = adminId,
            lastName = "Admin",
            firstName = "System",
            email = "admin@gmail.com",
            passwordHash = "hash",
            role = "ADMIN"
        )
        `when`(userRepository.findById(adminId)).thenReturn(Optional.of(admin))

        val ex = assertThrows(IllegalArgumentException::class.java) {
            adminUserService.updateStatus(adminId, false)
        }
        assertEquals("Không thể thay đổi trạng thái của tài khoản Quản trị viên (ADMIN)!", ex.message)
    }

    @Test
    @DisplayName("TC-ADMIN-USER-03: updateStatus thành công cho tài khoản USER")
    fun testUpdateStatus_SuccessForUser() {
        val userId = UUID.randomUUID()
        val user = User(
            id = userId,
            lastName = "Le",
            firstName = "Huy",
            email = "huy@gmail.com",
            passwordHash = "hash",
            role = "USER",
            isActive = true
        )
        `when`(userRepository.findById(userId)).thenReturn(Optional.of(user))
        `when`(userRepository.save(user)).thenReturn(user)

        val result = adminUserService.updateStatus(userId, false)

        assertFalse(result.isActive)
        verify(userRepository, times(1)).save(user)
    }

    @Test
    @DisplayName("TC-ADMIN-USER-04: bulkUpdateStatus tự động loại trừ ADMIN khỏi danh sách cập nhật")
    fun testBulkUpdateStatus_ExcludeAdmin() {
        val adminId = UUID.randomUUID()
        val userId = UUID.randomUUID()

        val admin = User(id = adminId, lastName = "Admin", firstName = "Sys", email = "admin@gmail.com", passwordHash = "h", role = "ADMIN")
        val user = User(id = userId, lastName = "Nguyen", firstName = "C", email = "c@gmail.com", passwordHash = "h", role = "USER")

        `when`(userRepository.findAllById(listOf(adminId, userId))).thenReturn(listOf(admin, user))

        val response = adminUserService.bulkUpdateStatus(listOf(adminId, userId), false)

        assertTrue(response.success)
        assertEquals("Đã cập nhật trạng thái cho 1 tài khoản.", response.message)
        assertFalse(user.isActive)
        assertTrue(admin.isActive) // Không bị đổi
    }

    @Test
    @DisplayName("TC-ADMIN-USER-05: deleteUser chặn không cho xóa tài khoản ADMIN")
    fun testDeleteUser_ProtectAdmin() {
        val adminId = UUID.randomUUID()
        val admin = User(id = adminId, lastName = "Admin", firstName = "Super", email = "ad@gmail.com", passwordHash = "h", role = "ADMIN")
        `when`(userRepository.findById(adminId)).thenReturn(Optional.of(admin))

        val ex = assertThrows(IllegalArgumentException::class.java) {
            adminUserService.deleteUser(adminId)
        }
        assertEquals("Không thể xóa tài khoản Quản trị viên (ADMIN)!", ex.message)
    }

    @Test
    @DisplayName("TC-ADMIN-USER-06: deleteUser dọn dữ liệu bảng con trước khi xóa tài khoản")
    fun testDeleteUser_CleansUpRelatedRecords() {
        val userId = UUID.randomUUID()
        val attemptId = UUID.randomUUID()
        val user = User(id = userId, lastName = "Le", firstName = "A", email = "a@gmail.com", passwordHash = "h", role = "USER")

        `when`(userRepository.findById(userId)).thenReturn(Optional.of(user))
        `when`(quizAttemptRepository.findByUserIdIn(listOf(userId))).thenReturn(
            listOf(QuizAttempt(id = attemptId, userId = userId, quizSetId = UUID.randomUUID()))
        )

        val response = adminUserService.deleteUser(userId)

        assertTrue(response.success)
        verify(quizAnswerRepository).deleteByAttemptIdIn(listOf(attemptId))
        verify(quizAttemptRepository).deleteByUserIdIn(listOf(userId))
        verify(userLessonProgressRepository).deleteByUserIdIn(listOf(userId))
        verify(notificationRepository).deleteByUserIdIn(listOf(userId))
        verify(userSettingRepository).deleteByUserIdIn(listOf(userId))
        verify(passwordResetOtpRepository).deleteByUserIdIn(listOf(userId))
        verify(userRepository).deleteById(userId)
    }

    @Test
    @DisplayName("TC-ADMIN-USER-07: getUsers sắp xếp ADMIN -> LECTURER -> USER")
    fun testGetUsers_SortingWithLecturer() {
        val user = User(
            id = UUID.randomUUID(),
            lastName = "Hoc",
            firstName = "Vien",
            email = "u@gmail.com",
            passwordHash = "h",
            role = "USER",
            createdAt = LocalDateTime.now().minusDays(20)
        )
        val lecturer = User(
            id = UUID.randomUUID(),
            lastName = "Giang",
            firstName = "Vien",
            email = "gv@gmail.com",
            passwordHash = "h",
            role = "LECTURER",
            createdAt = LocalDateTime.now().minusDays(5)
        )
        val admin = User(
            id = UUID.randomUUID(),
            lastName = "Quan",
            firstName = "Tri",
            email = "ad@gmail.com",
            passwordHash = "h",
            role = "ADMIN",
            createdAt = LocalDateTime.now().minusDays(1)
        )

        `when`(userRepository.findAll()).thenReturn(listOf(user, lecturer, admin))

        val result = adminUserService.getUsers(null)
        assertEquals(listOf("ADMIN", "LECTURER", "USER"), result.map { it.role })
    }

    @Test
    @DisplayName("TC-ADMIN-USER-08: createUser tạo tài khoản LECTURER thành công và chặn tạo vai trò ADMIN")
    fun testCreateUser_LecturerAndRejectAdmin() {
        val req = AdminCreateUserRequest(
            firstName = "Lan",
            lastName = "Nguyen",
            email = "lan.gv@gmail.com",
            phone = "0912345678",
            password = "Password@123",
            confirmPassword = "Password@123",
            role = "LECTURER"
        )
        `when`(userRepository.findByEmail("lan.gv@gmail.com")).thenReturn(null)
        `when`(passwordEncoder.encode("Password@123")).thenReturn("hashed_pw")
        `when`(userRepository.save(any(User::class.java))).thenAnswer {
            val u = it.arguments[0] as User
            u.copy(id = UUID.randomUUID())
        }

        val created = adminUserService.createUser(req)
        assertEquals("LECTURER", created.role)
        assertEquals("lan.gv@gmail.com", created.email)
        assertTrue(created.isActive)

        val mismatchReq = req.copy(confirmPassword = "Different@123")
        val exMismatch = assertThrows(IllegalArgumentException::class.java) {
            adminUserService.createUser(mismatchReq)
        }
        assertEquals("Mật khẩu xác nhận không khớp", exMismatch.message)

        val badReq = req.copy(role = "ADMIN")
        val ex = assertThrows(IllegalArgumentException::class.java) {
            adminUserService.createUser(badReq)
        }
        assertEquals("Vai trò chỉ được phép là USER hoặc LECTURER!", ex.message)
    }

    @Test
    @DisplayName("TC-ADMIN-USER-09: updateUserRole chuyển đổi USER <-> LECTURER và bảo vệ tài khoản ADMIN")
    fun testUpdateUserRole() {
        val userId = UUID.randomUUID()
        val user = User(id = userId, lastName = "Tran", firstName = "Binh", email = "binh@edu.vn", passwordHash = "h", role = "USER")
        `when`(userRepository.findById(userId)).thenReturn(Optional.of(user))
        `when`(userRepository.save(user)).thenReturn(user)

        val promoted = adminUserService.updateUserRole(userId, "LECTURER")
        assertEquals("LECTURER", promoted.role)

        val adminId = UUID.randomUUID()
        val admin = User(id = adminId, lastName = "Admin", firstName = "Root", email = "root@edu.vn", passwordHash = "h", role = "ADMIN")
        `when`(userRepository.findById(adminId)).thenReturn(Optional.of(admin))

        val ex = assertThrows(IllegalArgumentException::class.java) {
            adminUserService.updateUserRole(adminId, "LECTURER")
        }
        assertEquals("Không thể thay đổi vai trò của tài khoản Quản trị viên (ADMIN)!", ex.message)
    }
}
