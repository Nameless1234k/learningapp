package com.learningapp.api.controller

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.admin.*
import com.learningapp.api.service.AdminExamService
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
class AdminExamControllerTest {

    @Mock
    private lateinit var adminExamService: AdminExamService

    @InjectMocks
    private lateinit var adminExamController: AdminExamController

    private val sampleExam = AdminExamListResponse(
        id = UUID.randomUUID(),
        title = "Đề ôn tập Triết học Mác - Lênin",
        subjectId = UUID.randomUUID(),
        subjectName = "Triết học Mác - Lênin",
        totalQuestions = 30,
        timeLimit = 20,
        createdAt = "8/11/2026"
    )

    @Test
    @DisplayName("TC01 - Endpoint lấy danh sách đề thi trả về HTTP 200 và đúng số lượng")
    fun testGetExams_Success() {
        `when`(adminExamService.getExams(null, null)).thenReturn(listOf(sampleExam))

        val response = adminExamController.getExams(null, null)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertNotNull(response.body)
        assertEquals(1, response.body!!.size)
        assertEquals("Đề ôn tập Triết học Mác - Lênin", response.body!![0].title)
        assertEquals(20, response.body!![0].timeLimit)
    }

    @Test
    @DisplayName("TC02 - Endpoint tạo đề thi mới trả về HTTP 200")
    fun testCreateExam_Success() {
        val subjectId = UUID.randomUUID()
        val request = CreateOrUpdateExamRequest(
            title = "Đề thi mới",
            subjectId = subjectId,
            timeLimit = 15,
            questions = emptyList()
        )
        val detailResponse = AdminExamDetailResponse(
            id = UUID.randomUUID(),
            title = "Đề thi mới",
            subjectId = subjectId,
            subjectName = "Môn học A",
            timeLimit = 15,
            totalQuestions = 0,
            createdAt = "8/11/2026",
            questions = emptyList()
        )

        `when`(adminExamService.createExam(request)).thenReturn(detailResponse)

        val response = adminExamController.createExam(request)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertNotNull(response.body)
        assertEquals("Đề thi mới", response.body!!.title)
    }

    @Test
    @DisplayName("TC03 - Endpoint xóa đề thi trả về HTTP 200 kèm thông điệp thành công")
    fun testDeleteExam_Success() {
        val examId = UUID.randomUUID()
        `when`(adminExamService.deleteExam(examId)).thenReturn(ApiResponse(success = true, message = "Đã xóa đề thi thành công!"))

        val response = adminExamController.deleteExam(examId)

        assertEquals(HttpStatus.OK, response.statusCode)
        assertTrue(response.body!!.success)
    }
}
