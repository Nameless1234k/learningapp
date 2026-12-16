package com.learningapp.api.controller

import com.learningapp.api.constant.ApiEndpoints
import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.admin.AdminDocumentResponse
import com.learningapp.api.service.AdminDocumentService
import org.springframework.http.MediaType
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*
import org.springframework.web.multipart.MultipartFile
import java.util.UUID

/**
 * =========================================================================================
 * [TÊN FILE]: AdminDocumentController.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/controller/AdminDocumentController.kt
 * [TẦNG KIẾN TRÚC]: Controller (REST API dành cho Giảng viên - LECTURER)
 * [MỤC ĐÍCH]: Tiếp nhận HTTP request quản lý thư viện tài liệu PDF theo môn học.
 * =========================================================================================
 */
@RestController
@RequestMapping(ApiEndpoints.Admin.DOCUMENTS)
@CrossOrigin(origins = ["*"])
class AdminDocumentController(
    private val adminDocumentService: AdminDocumentService
) {
    @GetMapping
    fun getDocuments(
        @RequestParam(required = false) subjectId: UUID?,
        @RequestParam(required = false) keyword: String?
    ): ResponseEntity<List<AdminDocumentResponse>> {
        return ResponseEntity.ok(adminDocumentService.getDocuments(subjectId, keyword))
    }

    @PostMapping(consumes = [MediaType.MULTIPART_FORM_DATA_VALUE])
    fun createDocument(
        @RequestParam("subjectId") subjectId: UUID,
        @RequestParam(value = "fileName", required = false) fileName: String?,
        @RequestParam(value = "file", required = false) file: MultipartFile?
    ): ResponseEntity<AdminDocumentResponse> {
        return ResponseEntity.ok(adminDocumentService.createDocument(subjectId, file, fileName))
    }

    @PutMapping("/{id}", consumes = [MediaType.MULTIPART_FORM_DATA_VALUE])
    fun updateDocument(
        @PathVariable id: UUID,
        @RequestParam(value = "subjectId", required = false) subjectId: UUID?,
        @RequestParam(value = "fileName", required = false) fileName: String?,
        @RequestParam(value = "file", required = false) file: MultipartFile?
    ): ResponseEntity<AdminDocumentResponse> {
        return ResponseEntity.ok(adminDocumentService.updateDocument(id, subjectId, fileName, file))
    }

    @DeleteMapping("/{id}")
    fun deleteDocument(@PathVariable id: UUID): ResponseEntity<ApiResponse> {
        return ResponseEntity.ok(adminDocumentService.deleteDocument(id))
    }
}
