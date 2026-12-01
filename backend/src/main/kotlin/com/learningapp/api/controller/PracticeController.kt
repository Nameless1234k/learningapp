package com.learningapp.api.controller

import com.learningapp.api.constant.ApiEndpoints
import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.practice.PracticeDashboardResponse
import com.learningapp.api.dto.practice.PracticePlayQuizResponse
import com.learningapp.api.dto.practice.QuizAttemptSummaryDTO
import com.learningapp.api.dto.practice.SubmitQuizRequest
import com.learningapp.api.service.PracticeService
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*
import java.util.UUID

@RestController
@RequestMapping(ApiEndpoints.Practice.BASE)
@CrossOrigin(origins = ["*"])
class PracticeController(
    private val practiceService: PracticeService
) {

    /**
     * Lấy dữ liệu cho Tab Luyện tập
     * - userId: ID của người dùng đang đăng nhập (để lấy điểm cao nhất và phân loại Đã làm/Chưa làm)
     * - filter: ALL | COMPLETED | UNCOMPLETED
     */
    @GetMapping(ApiEndpoints.Practice.DASHBOARD)
    fun getDashboard(
        @RequestParam(required = false) userId: UUID?,
        @RequestParam(required = false) filter: String?
    ): ResponseEntity<PracticeDashboardResponse> {
        val response = practiceService.getDashboard(userId, filter)
        return ResponseEntity.ok(response)
    }

    /**
     * Bắt đầu làm bài thi - Lấy danh sách câu hỏi và lựa chọn
     */
    @GetMapping(ApiEndpoints.Practice.PLAY)
    fun getQuizPlay(@PathVariable id: UUID): ResponseEntity<PracticePlayQuizResponse> {
        val response = practiceService.getQuizPlay(id)
        return ResponseEntity.ok(response)
    }

    /**
     * Nộp bài thi và nhận kết quả điểm số
     */
    @PostMapping(ApiEndpoints.Practice.SUBMIT)
    fun submitQuiz(
        @PathVariable id: UUID,
        @RequestParam userId: UUID,
        @RequestBody request: SubmitQuizRequest
    ): ResponseEntity<*> {
        return try {
            val validRequest = if (request.quizSetId == id) request else request.copy(quizSetId = id)
            val result = practiceService.submitQuiz(userId, validRequest)
            ResponseEntity.ok(result)
        } catch (e: Exception) {
            ResponseEntity.badRequest().body(
                ApiResponse(success = false, message = e.message ?: "Nộp bài thi thất bại!")
            )
        }
    }

    /**
     * Lấy danh sách các lần làm bài của người dùng đối với một bộ đề
     */
    @GetMapping(ApiEndpoints.Practice.ATTEMPTS)
    fun getExamAttempts(
        @PathVariable id: UUID,
        @RequestParam userId: UUID
    ): ResponseEntity<*> {
        return try {
            val attempts: List<QuizAttemptSummaryDTO> = practiceService.getExamAttempts(id, userId)
            ResponseEntity.ok(attempts)
        } catch (e: Exception) {
            ResponseEntity.badRequest().body(
                ApiResponse(success = false, message = e.message ?: "Không thể tải lịch sử làm bài!")
            )
        }
    }

    /**
     * Lấy chi tiết kết quả và lời giải cho một lần làm bài đã lưu
     */
    @GetMapping(ApiEndpoints.Practice.ATTEMPT_REVIEW)
    fun getAttemptReview(
        @PathVariable attemptId: UUID,
        @RequestParam userId: UUID
    ): ResponseEntity<*> {
        return try {
            val review = practiceService.getAttemptReview(attemptId, userId)
            ResponseEntity.ok(review)
        } catch (e: Exception) {
            ResponseEntity.badRequest().body(
                ApiResponse(success = false, message = e.message ?: "Không thể tải lời giải bài thi!")
            )
        }
    }
}
