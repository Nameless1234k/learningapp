package com.learningapp.api.controller

import com.learningapp.api.constant.ApiEndpoints
import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.auth.*
import com.learningapp.api.service.AuthService
import com.learningapp.api.util.JwtUtil
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*

/**
 * =========================================================================================
 * [GIẢI THÍCH DÀNH CHO NGƯỜI HỌC CÓ NỀN TẢNG JAVA / PYTHON]:
 *
 * 1. @RestController:
 *    - Là sự kết hợp của @Controller + @ResponseBody trong Spring Boot (Java).
 *    - Tương tự như Blueprint / Router trong Python Flask / FastAPI.
 *    - Mọi dữ liệu mà các hàm bên trong trả về sẽ được tự động chuyển đổi thành chuỗi JSON (Serialization).
 *
 * 2. @RequestMapping(ApiEndpoints.Auth.BASE):
 *    - Khai báo tiền tố đường dẫn chung cho toàn bộ các API trong file này, ở đây là "/api/auth".
 *    - Giống như prefix="/api/auth" khi include router trong FastAPI (Python).
 *
 * 3. @CrossOrigin(origins = ["*"]):
 *    - Cho phép chia sẻ tài nguyên giữa các nguồn khác nhau (Cross-Origin Resource Sharing).
 *    - Nhờ có annotation này, ứng dụng Frontend (Flutter Web, Mobile, React...) mới có thể gọi được API
 *      mà không bị trình duyệt chặn vì chính sách bảo mật CORS.
 *
 * 4. Constructor Injection trong Kotlin:
 *    - Cú pháp: "class AuthController(private val authService: AuthService)"
 *    - Trong Java: bạn phải khai báo "private final AuthService authService;" và viết thêm hàm dựng @Autowired.
 *    - Trong Kotlin: viết ngay trên đầu class cực kỳ ngắn gọn và tự động khởi tạo dependency injection.
 * =========================================================================================
 */
@RestController
@RequestMapping(ApiEndpoints.Auth.BASE)
@CrossOrigin(origins = ["*"])
class AuthController(
    private val authService: AuthService,
    private val jwtUtil: JwtUtil
) {

    /**
     * API ĐĂNG KÝ TÀI KHOẢN MỚI
     * Đường dẫn: POST /api/auth/register
     *
     * @param request: Dữ liệu JSON từ client được tự động ép kiểu thành đối tượng RegisterRequest (@RequestBody)
     * @return: ResponseEntity chứa dữ liệu AuthResponse (nếu thành công) hoặc ApiResponse lỗi (nếu thất bại)
     */
    @PostMapping(ApiEndpoints.Auth.REGISTER)
    fun register(@RequestBody request: RegisterRequest) = ResponseEntity.ok(authService.register(request))

    @PostMapping(ApiEndpoints.Auth.LOGIN)
    fun login(@RequestBody request: LoginRequest) = ResponseEntity.ok(authService.login(request))

    @PostMapping(ApiEndpoints.Auth.FORGOT_PASSWORD)
    fun forgotPassword(@RequestBody request: ForgotPasswordRequest): ResponseEntity<ApiResponse> =
        ResponseEntity.ok(authService.forgotPassword(request))

    @PostMapping(ApiEndpoints.Auth.VERIFY_OTP)
    fun verifyOtp(@RequestBody request: VerifyOtpRequest): ResponseEntity<ApiResponse> =
        ResponseEntity.ok(authService.verifyOtp(request))

    @PostMapping(ApiEndpoints.Auth.RESET_PASSWORD)
    fun resetPassword(@RequestBody request: ResetPasswordRequest): ResponseEntity<ApiResponse> =
        ResponseEntity.ok(authService.resetPassword(request))

    @GetMapping(ApiEndpoints.Auth.VALIDATE_TOKEN)
    fun validateToken(@RequestHeader(value = "Authorization", required = false) authHeader: String?): ResponseEntity<*> {
        val token = authHeader?.removePrefix("Bearer ")?.trim()
        if (token.isNullOrEmpty() || !jwtUtil.validateToken(token)) {
            return ResponseEntity.status(401).body(ApiResponse(false, "Phiên đăng nhập đã hết hạn hoặc máy chủ đã khởi động lại!"))
        }
        val email = jwtUtil.extractEmail(token)
            ?: return ResponseEntity.status(401).body(ApiResponse(false, "Token không hợp lệ!"))
        val activeUser = authService.findActiveUserByEmail(email)
            ?: return ResponseEntity.status(401).body(ApiResponse(false, "Tài khoản không tồn tại hoặc đã bị khóa!"))

        return ResponseEntity.ok(
            mapOf(
                "valid" to true,
                "email" to activeUser.email,
                "role" to activeUser.role,
                "fullName" to "${activeUser.lastName} ${activeUser.firstName}".trim()
            )
        )
    }
}
