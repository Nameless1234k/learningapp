package com.learningapp.api

import com.fasterxml.jackson.databind.ObjectMapper
import com.learningapp.api.dto.admin.AdminCreateUserRequest
import com.learningapp.api.dto.admin.AdminSubjectRequest
import com.learningapp.api.dto.auth.LoginRequest
import com.learningapp.api.entity.SystemLogFilterOption
import com.learningapp.api.entity.User
import com.learningapp.api.repository.SystemLogFilterOptionRepository
import com.learningapp.api.repository.SystemLogRepository
import com.learningapp.api.repository.UserRepository
import com.learningapp.api.util.JwtUtil
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.springframework.beans.factory.annotation.Autowired
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc
import org.springframework.boot.test.context.SpringBootTest
import org.springframework.http.MediaType
import org.springframework.security.crypto.password.PasswordEncoder
import org.springframework.test.web.servlet.MockMvc
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*
import org.springframework.test.web.servlet.result.MockMvcResultMatchers.*
import java.util.UUID

@SpringBootTest
@AutoConfigureMockMvc
class SystemLogIntegrationTest {

    @Autowired private lateinit var mockMvc: MockMvc
    @Autowired private lateinit var objectMapper: ObjectMapper
    @Autowired private lateinit var userRepository: UserRepository
    @Autowired private lateinit var systemLogRepository: SystemLogRepository
    @Autowired private lateinit var systemLogFilterOptionRepository: SystemLogFilterOptionRepository
    @Autowired private lateinit var passwordEncoder: PasswordEncoder
    @Autowired private lateinit var jwtUtil: JwtUtil

    private lateinit var adminUser: User
    private lateinit var lecturerUser: User
    private lateinit var studentUser: User
    private lateinit var adminToken: String
    private lateinit var lecturerToken: String
    private lateinit var studentToken: String

    @BeforeEach
    fun setUp() {
        val suffix = UUID.randomUUID().toString().substring(0, 8)
        adminUser = userRepository.save(
            User(
                lastName = "Log",
                firstName = "Admin",
                email = "log_admin_$suffix@gmail.com",
                passwordHash = passwordEncoder.encode("Password@123"),
                role = "ADMIN"
            )
        )
        lecturerUser = userRepository.save(
            User(
                lastName = "Log",
                firstName = "Lecturer",
                email = "log_lec_$suffix@gmail.com",
                passwordHash = passwordEncoder.encode("Password@123"),
                role = "LECTURER"
            )
        )
        studentUser = userRepository.save(
            User(
                lastName = "Log",
                firstName = "Student",
                email = "log_stu_$suffix@gmail.com",
                passwordHash = passwordEncoder.encode("Password@123"),
                role = "USER"
            )
        )
        adminToken = jwtUtil.generateToken(adminUser.email)
        lecturerToken = jwtUtil.generateToken(lecturerUser.email)
        studentToken = jwtUtil.generateToken(studentUser.email)
    }

    @Test
    @DisplayName("LOG-INT-01: Chỉ ADMIN mới xem được /api/admin/system-logs (LECTURER và USER bị chặn 403)")
    fun testSystemLogsAccessControl() {
        mockMvc.perform(get("/api/admin/system-logs"))
            .andExpect(status().isUnauthorized)

        mockMvc.perform(get("/api/admin/system-logs").header("Authorization", "Bearer $studentToken"))
            .andExpect(status().isForbidden)

        mockMvc.perform(get("/api/admin/system-logs").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isForbidden)

        mockMvc.perform(get("/api/admin/system-logs").header("Authorization", "Bearer $adminToken"))
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.items").isArray)

        mockMvc.perform(get("/api/admin/system-logs/filters").header("Authorization", "Bearer $adminToken"))
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.modules").isArray)
    }

    @Test
    @DisplayName("LOG-INT-02: Tự động ghi nhận log khi đăng nhập (thành công/thất bại), giảng viên tạo môn học, admin tạo và xóa giảng viên")
    fun testEndToEndAuditTrailAndFilter() {
        val suffix = UUID.randomUUID().toString().substring(0, 8)

        // 1. Đăng nhập sai mật khẩu -> ghi log FAILED
        mockMvc.perform(
            post("/api/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(LoginRequest(lecturerUser.email, "WrongPass123")))
        ).andExpect(status().isBadRequest)

        // 2. Đăng nhập đúng -> ghi log SUCCESS
        mockMvc.perform(
            post("/api/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(LoginRequest(lecturerUser.email, "Password@123")))
        ).andExpect(status().isOk)

        // 3. Admin tạo tài khoản Giảng viên mới -> ghi log USER / CREATE
        val newGvEmail = "gv_audit_$suffix@gmail.com"
        val createdJson = mockMvc.perform(
            post("/api/admin/users")
                .header("Authorization", "Bearer $adminToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    objectMapper.writeValueAsString(
                        AdminCreateUserRequest("Anh", "Nguyen", newGvEmail, "0911222333", "Password@123", "Password@123", "LECTURER")
                    )
                )
        )
            .andExpect(status().isOk)
            .andReturn().response.contentAsString
        val newGvId = UUID.fromString(objectMapper.readTree(createdJson).get("id").asText())
        val newGvToken = jwtUtil.generateToken(newGvEmail)

        // 4. Giảng viên mới thêm môn học -> ghi log SUBJECT / CREATE
        mockMvc.perform(
            post("/api/admin/subjects")
                .header("Authorization", "Bearer $newGvToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(AdminSubjectRequest("LOG_$suffix", "Môn lịch sử test", 1)))
        ).andExpect(status().isOk)

        // 5. Admin xóa tài khoản Giảng viên đó -> không bị lỗi FK trên system_logs, log cũ vẫn còn
        mockMvc.perform(
            delete("/api/admin/users/$newGvId")
                .header("Authorization", "Bearer $adminToken")
        ).andExpect(status().isOk)

        // 6. Truy vấn API lọc log theo module=SUBJECT & actorRole=LECTURER & keyword=LOG_$suffix
        mockMvc.perform(
            get("/api/admin/system-logs")
                .param("module", "SUBJECT")
                .param("actorRole", "LECTURER")
                .param("status", "SUCCESS")
                .param("keyword", "LOG_$suffix")
                .header("Authorization", "Bearer $adminToken")
        )
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.items.length()").value(1))
            .andExpect(jsonPath("$.items[0].actorEmail").value(newGvEmail))
            .andExpect(jsonPath("$.items[0].action").value("CREATE"))

        // 7. Truy vấn API lọc log đăng nhập FAILED của lecturerUser
        mockMvc.perform(
            get("/api/admin/system-logs")
                .param("module", "AUTH")
                .param("action", "LOGIN")
                .param("status", "FAILED")
                .param("keyword", lecturerUser.email)
                .header("Authorization", "Bearer $adminToken")
        )
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.items.length()").value(1))

        assertTrue(systemLogRepository.count() >= 5)
    }

    @Test
    @DisplayName("LOG-INT-03: API /api/admin/system-logs/filters tải động danh mục từ DB và ẩn mục is_active = false")
    fun testDynamicFilterOptionsFromDatabase() {
        systemLogFilterOptionRepository.deleteAll()
        val s = UUID.randomUUID().toString().substring(0, 6).uppercase()
        systemLogFilterOptionRepository.saveAll(
            listOf(
                SystemLogFilterOption(category = "MODULE", code = "SUBJECT", label = "Môn học", displayOrder = 1, isActive = true),
                SystemLogFilterOption(category = "MODULE", code = "CUSTOM_$s", label = "Phân hệ mới $s", displayOrder = 2, isActive = true),
                SystemLogFilterOption(category = "MODULE", code = "HIDDEN_$s", label = "Đã ẩn", displayOrder = 3, isActive = false),
                SystemLogFilterOption(category = "ACTION", code = "CREATE", label = "Thêm mới", displayOrder = 1, isActive = true),
                SystemLogFilterOption(category = "ROLE", code = "LECTURER", label = "Giảng viên", displayOrder = 1, isActive = true),
                SystemLogFilterOption(category = "STATUS", code = "SUCCESS", label = "Thành công", displayOrder = 1, isActive = true)
            )
        )

        mockMvc.perform(get("/api/admin/system-logs/filters").header("Authorization", "Bearer $adminToken"))
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.modules.length()").value(3))
            .andExpect(jsonPath("$.modules[0].value").value("ALL"))
            .andExpect(jsonPath("$.modules[1].value").value("SUBJECT"))
            .andExpect(jsonPath("$.modules[2].value").value("CUSTOM_$s"))
            .andExpect(jsonPath("$.actions[1].value").value("CREATE"))
            .andExpect(jsonPath("$.roles[1].value").value("LECTURER"))
            .andExpect(jsonPath("$.statuses[1].value").value("SUCCESS"))
    }
}
