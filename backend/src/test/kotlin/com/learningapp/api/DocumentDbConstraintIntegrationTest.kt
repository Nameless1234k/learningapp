package com.learningapp.api

import com.fasterxml.jackson.databind.ObjectMapper
import com.learningapp.api.dto.admin.AdminSubjectRequest
import com.learningapp.api.dto.admin.AttachLessonDocumentRequest
import com.learningapp.api.entity.Document
import com.learningapp.api.entity.Subject
import com.learningapp.api.entity.User
import com.learningapp.api.repository.DocumentRepository
import com.learningapp.api.repository.LessonRepository
import com.learningapp.api.repository.SubjectRepository
import com.learningapp.api.repository.UserRepository
import com.learningapp.api.util.FileStorageHelper
import com.learningapp.api.util.JwtUtil
import org.apache.pdfbox.pdmodel.PDDocument
import org.apache.pdfbox.pdmodel.PDPage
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
import java.io.ByteArrayOutputStream
import java.time.LocalDateTime
import java.util.UUID

@SpringBootTest
@AutoConfigureMockMvc
class DocumentDbConstraintIntegrationTest {

    @Autowired private lateinit var mockMvc: MockMvc
    @Autowired private lateinit var objectMapper: ObjectMapper
    @Autowired private lateinit var userRepository: UserRepository
    @Autowired private lateinit var subjectRepository: SubjectRepository
    @Autowired private lateinit var lessonRepository: LessonRepository
    @Autowired private lateinit var documentRepository: DocumentRepository
    @Autowired private lateinit var passwordEncoder: PasswordEncoder
    @Autowired private lateinit var jwtUtil: JwtUtil

    private lateinit var adminToken: String
    private lateinit var lecturerToken: String
    private lateinit var studentToken: String

    @BeforeEach
    fun setUp() {
        val suffix = UUID.randomUUID().toString().substring(0, 8)
        val admin = userRepository.save(
            User(lastName = "A", firstName = "Admin", email = "doc_ad_$suffix@gmail.com", passwordHash = passwordEncoder.encode("Pass@123"), role = "ADMIN")
        )
        val lecturer = userRepository.save(
            User(lastName = "L", firstName = "Lecturer", email = "doc_lec_$suffix@gmail.com", passwordHash = passwordEncoder.encode("Pass@123"), role = "LECTURER")
        )
        val student = userRepository.save(
            User(lastName = "S", firstName = "Student", email = "doc_stu_$suffix@gmail.com", passwordHash = passwordEncoder.encode("Pass@123"), role = "USER")
        )
        adminToken = jwtUtil.generateToken(admin.email)
        lecturerToken = jwtUtil.generateToken(lecturer.email)
        studentToken = jwtUtil.generateToken(student.email)
    }

    private fun createDummyPdfBytes(): ByteArray {
        val baos = ByteArrayOutputStream()
        PDDocument().use { doc ->
            doc.addPage(PDPage())
            doc.save(baos)
        }
        return baos.toByteArray()
    }

    @Test
    @DisplayName("DOC-INT-01: Phân quyền /api/admin/documents và kiểm tra ràng buộc FK giữa Document - Lesson - Subject")
    fun testDocumentCrudAndForeignKeyConstraints() {
        // 1. Phân quyền: ADMIN & USER bị 403, chưa đăng nhập bị 401
        mockMvc.perform(get("/api/admin/documents")).andExpect(status().isUnauthorized)
        mockMvc.perform(get("/api/admin/documents").header("Authorization", "Bearer $adminToken")).andExpect(status().isForbidden)
        mockMvc.perform(get("/api/admin/documents").header("Authorization", "Bearer $studentToken")).andExpect(status().isForbidden)
        mockMvc.perform(get("/api/admin/documents").header("Authorization", "Bearer $lecturerToken")).andExpect(status().isOk)

        // 2. Giảng viên tạo môn học
        val suffix = UUID.randomUUID().toString().substring(0, 8)
        val subJson = mockMvc.perform(
            post("/api/admin/subjects")
                .header("Authorization", "Bearer $lecturerToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(AdminSubjectRequest("DOC_$suffix", "Môn tài liệu $suffix", 1)))
        ).andExpect(status().isOk).andReturn().response.contentAsString
        val subjectId = UUID.fromString(objectMapper.readTree(subJson).get("id").asText())

        // 3. Giảng viên tải lên tài liệu PDF (tự đếm 1 trang)
        val pdfFile = MockMultipartFile("file", "giao_trinh_$suffix.pdf", "application/pdf", createDummyPdfBytes())
        val docJson = mockMvc.perform(
            multipart("/api/admin/documents")
                .file(pdfFile)
                .param("subjectId", subjectId.toString())
                .header("Authorization", "Bearer $lecturerToken")
        )
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.totalPages").value(1))
            .andReturn().response.contentAsString
        val docId = UUID.fromString(objectMapper.readTree(docJson).get("id").asText())

        // 4. Giảng viên tạo 2 bài học rồi gắn cùng tài liệu docId vào cả 2 bài
        val l1Json = mockMvc.perform(
            multipart("/api/admin/lessons")
                .param("title", "Bài 1")
                .param("subjectId", subjectId.toString())
                .param("lessonNo", "1")
                .header("Authorization", "Bearer $lecturerToken")
        ).andExpect(status().isOk).andReturn().response.contentAsString
        val lesson1Id = UUID.fromString(objectMapper.readTree(l1Json).get("id").asText())

        val l2Json = mockMvc.perform(
            multipart("/api/admin/lessons")
                .param("title", "Bài 2")
                .param("subjectId", subjectId.toString())
                .param("lessonNo", "2")
                .header("Authorization", "Bearer $lecturerToken")
        ).andExpect(status().isOk).andReturn().response.contentAsString
        val lesson2Id = UUID.fromString(objectMapper.readTree(l2Json).get("id").asText())

        mockMvc.perform(
            put("/api/admin/lessons/$lesson1Id/document")
                .header("Authorization", "Bearer $lecturerToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(AttachLessonDocumentRequest(docId)))
        ).andExpect(status().isOk).andExpect(jsonPath("$.documentId").value(docId.toString()))

        mockMvc.perform(
            put("/api/admin/lessons/$lesson2Id/document")
                .header("Authorization", "Bearer $lecturerToken")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(AttachLessonDocumentRequest(docId)))
        ).andExpect(status().isOk).andExpect(jsonPath("$.documentId").value(docId.toString()))

        // 5. Xóa Bài 1 -> Tài liệu docId KHÔNG bị xóa vì Bài 2 vẫn đang dùng!
        mockMvc.perform(delete("/api/admin/lessons/$lesson1Id").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isOk)
        assertTrue(documentRepository.findById(docId).isPresent)
        assertEquals(docId, lessonRepository.findById(lesson2Id).get().documentId)

        // 6. Xóa Tài liệu docId -> Tự động gỡ liên kết khỏi Bài 2 (documentId = null), không lỗi FK, Bài 2 vẫn tồn tại!
        mockMvc.perform(delete("/api/admin/documents/$docId").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.success").value(true))
        assertTrue(documentRepository.findById(docId).isEmpty)
        assertNull(lessonRepository.findById(lesson2Id).get().documentId)

        // 7. Xóa Bài 2 rồi mới xóa được Môn học
        mockMvc.perform(delete("/api/admin/lessons/$lesson2Id").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isOk)
        mockMvc.perform(delete("/api/admin/subjects/$subjectId").header("Authorization", "Bearer $lecturerToken"))
            .andExpect(status().isOk)
        assertTrue(subjectRepository.findById(subjectId).isEmpty)

        // Dọn thư mục tạm sau test
        val testSubDir = java.io.File(FileStorageHelper.uploadDir, "DOC_$suffix")
        if (testSubDir.exists()) testSubDir.deleteRecursively()
    }

    @Test
    @DisplayName("DOC-INT-02: GET /api/admin/documents sắp xếp tài liệu theo ngày tạo tăng dần (tạo sớm nhất lên đầu)")
    fun testGetDocuments_SortedByCreatedAtAsc() {
        val suffix = UUID.randomUUID().toString().substring(0, 8)
        val subject = subjectRepository.save(
            Subject(code = "SORT_$suffix", name = "Môn sắp xếp $suffix", displayOrder = 99)
        )
        val sid = subject.id!!
        val baseTime = LocalDateTime.of(2026, 12, 10, 8, 0, 0)

        documentRepository.saveAll(
            listOf(
                Document(subjectId = sid, fileName = "c_muon_nhat.pdf", createdAt = baseTime.plusDays(2)),
                Document(subjectId = sid, fileName = "a_som_nhat.pdf", createdAt = baseTime),
                Document(subjectId = sid, fileName = "b_giua.pdf", createdAt = baseTime.plusDays(1))
            )
        )

        mockMvc.perform(
            get("/api/admin/documents")
                .param("subjectId", sid.toString())
                .header("Authorization", "Bearer $lecturerToken")
        )
            .andExpect(status().isOk)
            .andExpect(jsonPath("$.length()").value(3))
            .andExpect(jsonPath("$[0].fileName").value("a_som_nhat.pdf"))
            .andExpect(jsonPath("$[1].fileName").value("b_giua.pdf"))
            .andExpect(jsonPath("$[2].fileName").value("c_muon_nhat.pdf"))
    }
}
