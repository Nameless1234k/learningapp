package com.learningapp.api.controller

import com.learningapp.api.constant.ApiEndpoints
import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.admin.*
import com.learningapp.api.service.AdminExamService
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*
import java.util.UUID

@RestController
@RequestMapping(ApiEndpoints.Admin.EXAMS)
@CrossOrigin(origins = ["*"])
class AdminExamController(
    private val adminExamService: AdminExamService
) {

    @GetMapping
    fun getExams(
        @RequestParam(required = false) subjectId: UUID?,
        @RequestParam(required = false) keyword: String?
    ): ResponseEntity<List<AdminExamListResponse>> {
        val exams = adminExamService.getExams(subjectId, keyword)
        return ResponseEntity.ok(exams)
    }

    @GetMapping("/{id}")
    fun getExamDetail(@PathVariable id: UUID): ResponseEntity<AdminExamDetailResponse> {
        val exam = adminExamService.getExamDetail(id)
        return ResponseEntity.ok(exam)
    }

    @PostMapping
    fun createExam(@RequestBody request: CreateOrUpdateExamRequest): ResponseEntity<AdminExamDetailResponse> {
        val response = adminExamService.createExam(request)
        return ResponseEntity.ok(response)
    }

    @PutMapping("/{id}")
    fun updateExam(
        @PathVariable id: UUID,
        @RequestBody request: CreateOrUpdateExamRequest
    ): ResponseEntity<AdminExamDetailResponse> {
        val response = adminExamService.updateExam(id, request)
        return ResponseEntity.ok(response)
    }

    @DeleteMapping("/{id}")
    fun deleteExam(@PathVariable id: UUID): ResponseEntity<ApiResponse> {
        val response = adminExamService.deleteExam(id)
        return ResponseEntity.ok(response)
    }

    @PostMapping("/bulk-delete")
    fun bulkDeleteExams(@RequestBody request: BulkDeleteRequest): ResponseEntity<ApiResponse> {
        val response = adminExamService.bulkDeleteExams(request.ids)
        return ResponseEntity.ok(response)
    }
}
