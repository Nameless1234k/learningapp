package com.learningapp.api.exception

import com.learningapp.api.dto.ApiResponse
import org.springframework.dao.DataIntegrityViolationException
import org.springframework.http.HttpStatus
import org.springframework.http.ResponseEntity
import org.springframework.http.converter.HttpMessageNotReadableException
import org.springframework.security.access.AccessDeniedException
import org.springframework.web.HttpRequestMethodNotSupportedException
import org.springframework.web.bind.MethodArgumentNotValidException
import org.springframework.web.bind.annotation.ExceptionHandler
import org.springframework.web.bind.annotation.RestControllerAdvice
import org.springframework.web.servlet.resource.NoResourceFoundException

/**
 * =========================================================================================
 * 1. @RestControllerAdvice là gì?
 *    - Trong Spring Boot (Java), đây là một "Bộ đón bắt ngoại lệ tập trung" (Global Exception Handler).
 *    - Hoạt động giống như việc bạn bọc toàn bộ các route trong một khối "try...except" lớn trong Python Flask/FastAPI.
 *    - Khi bất kỳ Controller nào trong hệ thống quăng ra một Exception (lỗi), thay vì làm server sập
 *      hoặc trả về trang HTML 500 kèm StackTrace xấu xí, nó sẽ rơi vào đây để xử lý.
 *
 * 2. @ExceptionHandler(TênNgoạiLệ::class):
 *    - Chỉ định hàm bên dưới sẽ chịu trách nhiệm bắt loại ngoại lệ nào.
 *    - Tương tự như "except IllegalArgumentException as ex:" trong Python.
 * =========================================================================================
 */
@RestControllerAdvice
class GlobalExceptionHandler {

    /**
     * Bắt các ngoại lệ do logic nghiệp vụ chủ động ném ra (ví dụ: mật khẩu sai, tài khoản đã tồn tại, OTP hết hạn).
     * Trả về HTTP 400 (Bad Request).
     */
    @ExceptionHandler(IllegalArgumentException::class)
    fun handleIllegalArgumentException(ex: IllegalArgumentException): ResponseEntity<ApiResponse> {
        val message = ex.message ?: "Yêu cầu không hợp lệ."
        return ResponseEntity
            .status(HttpStatus.BAD_REQUEST)
            .body(ApiResponse(success = false, message = message))
    }

    /**
     * Bắt lỗi khi người dùng gửi JSON sai cú pháp hoặc sai kiểu dữ liệu (ví dụ thiếu dấu ngoặc nhọn, gửi chuỗi vào ô số).
     * Trả về HTTP 400 (Bad Request).
     */
    @ExceptionHandler(HttpMessageNotReadableException::class)
    fun handleHttpMessageNotReadable(ex: HttpMessageNotReadableException): ResponseEntity<ApiResponse> {
        return ResponseEntity
            .status(HttpStatus.BAD_REQUEST)
            .body(ApiResponse(success = false, message = "Dữ liệu gửi lên sai định dạng JSON hoặc thiếu trường bắt buộc."))
    }

    /**
     * Bắt lỗi khi các trường dữ liệu không vượt qua validation (nếu dùng các annotation như @NotBlank, @Size).
     */
    @ExceptionHandler(MethodArgumentNotValidException::class)
    fun handleValidationException(ex: MethodArgumentNotValidException): ResponseEntity<ApiResponse> {
        val firstError = ex.bindingResult.fieldErrors.firstOrNull()?.defaultMessage ?: "Dữ liệu không hợp lệ."
        return ResponseEntity
            .status(HttpStatus.BAD_REQUEST)
            .body(ApiResponse(success = false, message = firstError))
    }

    /**
     * Bắt lỗi khi gọi sai phương thức HTTP (ví dụ API là POST nhưng client lại gọi bằng GET).
     * Trả về HTTP 405 (Method Not Allowed).
     */
    @ExceptionHandler(HttpRequestMethodNotSupportedException::class)
    fun handleMethodNotSupported(ex: HttpRequestMethodNotSupportedException): ResponseEntity<ApiResponse> {
        return ResponseEntity
            .status(HttpStatus.METHOD_NOT_ALLOWED)
            .body(ApiResponse(success = false, message = "Phương thức HTTP không được hỗ trợ: ${ex.method}"))
    }

    /**
     * Bắt lỗi vi phạm ràng buộc cơ sở dữ liệu (ví dụ: trùng khóa unique key, vi phạm foreign key).
     * Trả về HTTP 400 (Bad Request) kèm thông điệp rõ ràng, tránh trả về 500.
     */
    @ExceptionHandler(DataIntegrityViolationException::class)
    fun handleDataIntegrityViolation(ex: DataIntegrityViolationException): ResponseEntity<ApiResponse> {
        val rootCause = ex.rootCause?.message ?: ex.message ?: ""
        println("[SERVER DB CONSTRAINT LOG]: $rootCause")

        val message = when {
            rootCause.contains("uq_lessons_subject_no", ignoreCase = true) ->
                "Số thứ tự bài học này đã được sử dụng trong môn học! Vui lòng chọn số khác."
            rootCause.contains("uq_quiz_question_order", ignoreCase = true) ->
                "Thứ tự câu hỏi trong đề thi bị trùng lặp!"
            rootCause.contains("duplicate key", ignoreCase = true) ->
                "Dữ liệu gửi lên đã tồn tại trong hệ thống (trùng lặp dữ liệu)!"
            rootCause.contains("violates foreign key", ignoreCase = true) ->
                "Không thể thực hiện thao tác do dữ liệu đang được liên kết với đối tượng khác!"
            else -> "Thao tác cơ sở dữ liệu không hợp lệ hoặc vi phạm ràng buộc dữ liệu."
        }

        return ResponseEntity
            .status(HttpStatus.BAD_REQUEST)
            .body(ApiResponse(success = false, message = message))
    }

    /**
     * Bắt lỗi khi không tìm thấy endpoint hoặc tài nguyên tĩnh (HTTP 404 Not Found).
     */
    @ExceptionHandler(NoResourceFoundException::class)
    fun handleNoResourceFound(ex: NoResourceFoundException): ResponseEntity<ApiResponse> {
        return ResponseEntity
            .status(HttpStatus.NOT_FOUND)
            .body(ApiResponse(success = false, message = "Không tìm thấy đường dẫn hoặc tài nguyên: /${ex.resourcePath}"))
    }

    @ExceptionHandler(AccessDeniedException::class)
    fun handleAccessDenied(ex: AccessDeniedException): ResponseEntity<ApiResponse> {
        return ResponseEntity
            .status(HttpStatus.FORBIDDEN)
            .body(ApiResponse(success = false, message = "Bạn không có quyền thực hiện thao tác này!"))
    }

    /**
     * Bắt lỗi khi máy chủ AI (RAG Server) chưa khởi động hoặc không thể kết nối.
     * Trả về HTTP 503 (Service Unavailable).
     */
    @ExceptionHandler(AiServiceUnavailableException::class)
    fun handleAiServiceUnavailable(ex: AiServiceUnavailableException): ResponseEntity<ApiResponse> {
        val message = ex.message ?: "Máy chủ AI hiện không khả dụng."
        return ResponseEntity
            .status(HttpStatus.SERVICE_UNAVAILABLE)
            .body(ApiResponse(success = false, message = message))
    }

    /**
     * Lưới an toàn cuối cùng: Bắt tất cả các lỗi chưa lường trước khác (ví dụ: NullPointerException, lỗi DB, mất kết nối mạng server).
     * Trả về HTTP 500 (Internal Server Error) và ẩn đi các thông tin nhạy cảm của server.
     */
    @ExceptionHandler(Exception::class)
    fun handleGeneralException(ex: Exception): ResponseEntity<ApiResponse> {
        // Trong môi trường thật, ta sẽ ghi log lỗi này vào file log để lập trình viên theo dõi
        println("[SERVER ERROR LOG]: ${ex.javaClass.simpleName} - ${ex.message}")
        
        return ResponseEntity
            .status(HttpStatus.INTERNAL_SERVER_ERROR)
            .body(ApiResponse(success = false, message = "Đã xảy ra lỗi nội bộ trên máy chủ. Vui lòng thử lại sau."))
    }
}
