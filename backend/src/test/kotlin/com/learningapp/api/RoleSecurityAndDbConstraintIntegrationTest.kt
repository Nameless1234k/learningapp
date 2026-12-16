package com.learningapp.api

import com.fasterxml.jackson.databind.ObjectMapper
import com.learningapp.api.dto.admin.AdminCreateUserRequest
import com.learningapp.api.dto.admin.AdminSubjectRequest
import com.learningapp.api.dto.admin.CreateOrUpdateExamRequest
import com.learningapp.api.dto.admin.QuestionDTO
import com.learningapp.api.dto.admin.QuestionOptionDTO
import com.learningapp.api.dto.admin.UpdateUserRoleRequest
import com.learningapp.api.entity.User
import com.learningapp.api.repository.LessonRepository
import com.learningapp.api.repository.QuizSetRepository
import com.learningapp.api.repository.SubjectRepository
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
import org.springframework.mock.web.MockMultipartFile
import org.springframework.security.crypto.password.PasswordEncoder
import org.springframework.test.web.servlet.MockMvc
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*
import org.springframework.test.web.servlet.result.MockMvcResultMatchers.*
import java.util.UUID

@SpringBootTest
@AutoConfigureMockMvc
class RoleSecurityAndDbConstraintIntegrationTest {

    @Autowired private lateinit var mockMvc: MockMvc
    @Autowired private lateinit var objectMapper: ObjectMapper
    @Autowired private lateinit var userRepository: UserRepository
    @Autowired private lateinit var subjectRepository: SubjectRepository
    @Autowired private lateinit var lessonRepository: LessonRepository
    @Autowired private lateinit var quizSetRepository: QuizSetRepository
    @Autowired private lateinit var passwordEncoder: PasswordEncoder
    @Autowired private lateinit var jwtUtil: JwtUtil

    private lateinit var adminUser: User
    private lateinit var lecturerUser: User
    private lateinit var normalUser: User

    private lateinit var adminToken: String
    private lateinit var lecturerToken: String
    private lateinit var userToken: String

    @BeforeEach
    fun setUp() {
        val suffix = UUID.randomUUID().toString().substring(0, 8)
        adminUser = userRepository.save(
            User(
                lastName = "System",
                firstName = "Admin",
                email = "admin_$suffix@gmail.com",
                passwordHash = passwordEncoder.encode("Pass@123"),
                role = "ADMIN",
                isActive = true
            )
        )
        lecturerUser = userRepository.save(
            User(
                lastName = "Giang",
                firstName = "Vien",
                email = "lecturer_$suffix@gmail.com",
                passwordHash = passwordEncoder.encode("Pass@123"),
                role = "LECTURER",
                isActive = true
            )
        )
        normalUser = userRepository.save(
            User(
                lastName = "Hoc",
                firstName = "Vien",
                email = "student_$suffix@gmail.com",
                passwordHash = passwordEncoder.encode("Pass@123"),
                role = "USER",
                isActive = true
            )
        )

        adminToken = jwtUtil.generateToken(adminUser.email)
        lecturerToken = jwtUtil.generateToken(lecturerUser.email)
        userToken = jwtUtil.generateToken(normalUser.email)
    }

    @Test
    @DisplayName("SEC-01: Chưa đăng nhập gọi /api/admin/** bị chặn HTTP 401")
    fun testUnauthenticatedBlocked() {
        mockMvc.perform(get("/api/admin/users"))
            .andExpect(status().isUnauthorized)
            .andExpect(jsonPath("$.success").value(false))

        mockMvc.perform(get("/api/admin/subjects"))
            .andExpect(status().isUnauthorized)
    }

    @Test
    @DisplayName("SEC-02: Phân quyền tách biệt ADMIN (Quản lý tài khoản) và LECTURER (Môn học, Bài học, Đề thi)")
    fun testRoleSeparationBetweenAdminLecturerAndUser() {
        // USER thường bị chặn cả 2 cổng
        mockMvc.perform(get("/api/admin/users").header("Authorization", "Bearer $userToken"))
            .andExpect(status().isForbidden)
        mockMvc.perform(get("/api/admin/subjects").header("Authorization", "Bearer $userToken"))
            .andExpect(status().isForbidden)

        // LECTURER truy cập được Môn học, Bài học, Đề thi nhưng bị chặn Quản lý tài khoản & Thông báo
        mockMvc.perform(get("/api/admin/subjects").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isOk)
        mockMvc.perform(get("/api/admin/lessons").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isOk)
        mockMvc.perform(get("/api/admin/exams").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isOk)

        mockMvc.perform(get("/api/admin/users").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isForbidden)
        mockMvc.perform(get("/api/admin/notifications/types").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isForbidden)

        // ADMIN truy cập được Quản lý tài khoản & Thông báo nhưng bị chặn giao diện Học liệu / Đề thi
        mockMvc.perform(get("/api/admin/users").header("Authorization", "Bearer $adminToken"))
            .andExpect(status().isOk)
        mockMvc.perform(get("/api/admin/notifications/types").header("Authorization", "Bearer $adminToken"))
            .andExpect(status().isOk)

        mockMvc.perform(get("/api/admin/subjects").header("Authorization", "Bearer $adminToken"))
            .andExpect(status().isForbidden)
        mockMvc.perform(get("/api/admin/lessons").header("Authorization", "Bearer $adminToken"))
            .andExpect(status().isForbidden)
        mockMvc.perform(get("/api/admin/exams").header("Authorization", "Bearer $adminToken"))
            .andExpect(status().isForbidden)
    }

    @Test
    @DisplayName("SEC-03: Token của tài khoản bị khóa (isActive = false) hoặc bị đổi role bị cập nhật hiệu lực tức thì")
    fun testLockedAndRoleChangedUserEnforcement() {
        // Admin hạ quyền lecturer -> USER
        mockMvc.perform(
            put("/api/admin/users/${lecturerUser.id}/role")
                .header("Authorization", "Bearer $adminToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(UpdateUserRoleRequest("USER")))
        )
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.role").value("USER"))

        // Token cũ của lecturer giờ bị 403 khi gọi route giảng viên
        mockMvc.perform(get("/api/admin/subjects").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isForbidden)

        // validate-token đồng bộ đúng role mới
        mockMvc.perform(get("/api/auth/validate-token").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.role").value("USER"))

        // Admin khóa tài khoản này
        mockMvc.perform(
            put("/api/admin/users/${lecturerUser.id}/status")
                .header("Authorization", "Bearer $adminToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content("""{"isActive": false}""")
        ).andExpect(status().isOk)

        // validate-token trả 401 ngay lập tức
        mockMvc.perform(get("/api/auth/validate-token").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isUnauthorized)
    }

    @Test
    @DisplayName("DB-01: Giảng viên thêm Môn học, Bài học, Đề thi -> Admin xóa Giảng viên vẫn thành công và giữ nguyên học liệu")
    fun testLecturerCreatesContentThenAdminDeletesLecturerPreservingMaterials() {
        // 1. Admin tạo tài khoản Giảng viên mới
        val suffix = UUID.randomUUID().toString().substring(0, 8)
        val createUserReq = AdminCreateUserRequest(
            firstName = "Minh",
            lastName = "Le",
            email = "new_gv_$suffix@gmail.com",
            phone = "0988777666",
            password = "Password@123",
            confirmPassword = "Password@123",
            role = "LECTURER"
        )
        val createdUserJson = mockMvc.perform(
            post("/api/admin/users")
                .header("Authorization", "Bearer $adminToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(createUserReq))
        )
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.role").value("LECTURER"))
            .andReturn().response.contentAsString

        val newLecturerId = UUID.fromString(objectMapper.readTree(createdUserJson).get("id").asText())
        val newLecturerToken = jwtUtil.generateToken("new_gv_$suffix@gmail.com")

        // 2. Giảng viên tạo Môn học
        val subjectJson = mockMvc.perform(
            post("/api/admin/subjects")
                .header("Authorization", "Bearer $newLecturerToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(AdminSubjectRequest("SUB_$suffix", "Môn học test $suffix", 1)))
        )
            .andExpect(status().isOk)
            .andReturn().response.contentAsString
        val subjectId = UUID.fromString(objectMapper.readTree(subjectJson).get("id").asText())
        assertEquals(newLecturerId, subjectRepository.findById(subjectId).get().createdBy)

        // 3. Giảng viên tạo Bài học (không kèm file)
        val lessonJson = mockMvc.perform(
            multipart("/api/admin/lessons")
                .param("title", "Bài học kiểm thử")
                .param("subjectId", subjectId.toString())
                .param("lessonNo", "1")
                .header("Authorization", "Bearer $newLecturerToken")
        )
            .andExpect(status().isOk)
            .andReturn().response.contentAsString
        val lessonId = UUID.fromString(objectMapper.readTree(lessonJson).get("id").asText())
        assertEquals(newLecturerId, lessonRepository.findById(lessonId).get().createdBy)

        // 4. Giảng viên tạo Đề thi
        val examReq = CreateOrUpdateExamRequest(
            title = "Đề kiểm thử $suffix",
            subjectId = subjectId,
            timeLimit = 15,
            questions = listOf(
                QuestionDTO(
                    lessonId = lessonId,
                    content = "Câu hỏi 1?",
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "Đúng", isCorrect = true),
                        QuestionOptionDTO(optionKey = "B", content = "Sai", isCorrect = false)
                    )
                )
            )
        )
        val examJson = mockMvc.perform(
            post("/api/admin/exams")
                .header("Authorization", "Bearer $newLecturerToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(examReq))
        )
            .andExpect(status().isOk)
            .andReturn().response.contentAsString
        val examId = UUID.fromString(objectMapper.readTree(examJson).get("id").asText())
        assertEquals(newLecturerId, quizSetRepository.findById(examId).get().createdBy)

        // 5. Không thể xóa môn học khi còn bài học/đề thi (kiểm tra ràng buộc FK)
        mockMvc.perform(
            delete("/api/admin/subjects/$subjectId")
                .header("Authorization", "Bearer $newLecturerToken")
        )
            .andExpect(status().isBadRequest)
            .andExpect(jsonPath("$.success").value(false))

        // 6. Admin xóa tài khoản Giảng viên -> Không bị lỗi ràng buộc FK, học liệu vẫn còn!
        mockMvc.perform(
            delete("/api/admin/users/$newLecturerId")
                .header("Authorization", "Bearer $adminToken")
        )
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.success").value(true))

        assertTrue(userRepository.findById(newLecturerId).isEmpty)
        assertTrue(subjectRepository.findById(subjectId).isPresent)
        assertTrue(lessonRepository.findById(lessonId).isPresent)
        assertTrue(quizSetRepository.findById(examId).isPresent)
    }
}
