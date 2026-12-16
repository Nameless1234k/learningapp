package com.learningapp.api.controller

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.admin.AdminDocumentResponse
import com.learningapp.api.service.AdminDocumentService
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertTrue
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
class AdminDocumentControllerTest {

    @Mock
    private lateinit var adminDocumentService: AdminDocumentService

    @InjectMocks
    private lateinit var controller: AdminDocumentController

    private val sampleDoc = AdminDocumentResponse(
        id = UUID.randomUUID(),
        subjectId = UUID.randomUUID(),
        subjectName = "Triết học Mác - Lênin",
        subjectCode = "TRIET_HOC",
        fileName = "bai1.pdf",
        filePath = "/api/documents/files/TRIET_HOC/bai1.pdf",
        totalPages = 10,
        linkedLessonsCount = 1,
        createdAt = "2026-12-16 10:00:00",
        updatedAt = "2026-12-16 10:00:00"
    )

    @Test
    @DisplayName("TC-DOC-CTRL-01: GET /api/admin/documents trả về danh sách tài liệu HTTP 200")
    fun testGetDocuments() {
        `when`(adminDocumentService.getDocuments(null, null)).thenReturn(listOf(sampleDoc))

        val res = controller.getDocuments(null, null)
        assertEquals(HttpStatus.OK, res.statusCode)
        assertEquals(1, res.body!!.size)
    }

    @Test
    @DisplayName("TC-DOC-CTRL-02: DELETE /api/admin/documents/{id} trả về HTTP 200")
    fun testDeleteDocument() {
        `when`(adminDocumentService.deleteDocument(sampleDoc.id)).thenReturn(ApiResponse(true, "Đã xóa tài liệu thành công."))

        val res = controller.deleteDocument(sampleDoc.id)
        assertEquals(HttpStatus.OK, res.statusCode)
        assertTrue(res.body!!.success)
    }
}
