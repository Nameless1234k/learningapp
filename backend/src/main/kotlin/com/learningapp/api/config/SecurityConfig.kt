package com.learningapp.api.config

import com.fasterxml.jackson.databind.ObjectMapper
import com.learningapp.api.dto.ApiResponse
import jakarta.servlet.http.HttpServletResponse
import org.springframework.context.annotation.Bean
import org.springframework.context.annotation.Configuration
import org.springframework.http.HttpMethod
import org.springframework.http.MediaType
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity
import org.springframework.security.config.annotation.web.builders.HttpSecurity
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity
import org.springframework.security.config.http.SessionCreationPolicy
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder
import org.springframework.security.crypto.password.PasswordEncoder
import org.springframework.security.web.SecurityFilterChain
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter
import java.nio.charset.StandardCharsets

// =========================================================================================
// [GIẢI THÍCH DÀNH CHO NGƯỜI HỌC CÓ NỀN TẢNG JAVA / PYTHON]:
//
// 1. @Configuration là gì?
//    - Báo cho Spring Boot biết đây là một file CẤU HÌNH (Configuration Class).
//    - Spring sẽ đọc file này khi khởi động và tạo các Bean cần thiết vào Spring Container (IoC Container).
//
// 2. @Bean là gì?
//    - Tương tự như việc bạn viết một hàm khởi tạo object và đăng ký vào bộ nhớ chung của ứng dụng.
//    - Bất kỳ class nào khác (như AuthService) cần PasswordEncoder thì Spring sẽ tự lấy Bean này đưa vào.
//
// 3. Spring Security:
//    - Khung bảo mật tiêu chuẩn công nghiệp của hệ sinh thái Java/Spring.
//    - Quản lý việc băm mật khẩu, phân quyền truy cập endpoint và cấu hình CORS / CSRF.
// =========================================================================================

@Configuration
@EnableWebSecurity
@EnableMethodSecurity
class SecurityConfig(
    private val jwtAuthenticationFilter: JwtAuthenticationFilter,
    private val objectMapper: ObjectMapper
) {

    // Khởi tạo Bean mã hóa mật khẩu bằng thuật toán BCrypt.
    // BCrypt tự động thêm muối (Salt) ngẫu nhiên vào mật khẩu, chống tấn công Rainbow Table.
    @Bean
    fun passwordEncoder(): PasswordEncoder {
        return BCryptPasswordEncoder()
    }

    // Cấu hình CORS chi tiết cho phép mọi nguồn (Origin), mọi phương thức (GET, POST, OPTIONS, HEAD...)
    // Giúp Flutter Web và các thiết bị di động truy cập API và tải file PDF không bị chặn bởi trình duyệt
    @Bean
    fun corsConfigurationSource(): org.springframework.web.cors.CorsConfigurationSource {
        val configuration = org.springframework.web.cors.CorsConfiguration()
        // Cho phép tất cả các nguồn gọi đến (bao gồm Flutter Web localhost và IP thiết bị di động)
        configuration.allowedOriginPatterns = listOf("*")
        // Cho phép đầy đủ các phương thức HTTP cần thiết
        configuration.allowedMethods = listOf("GET", "POST", "PUT", "DELETE", "OPTIONS", "HEAD")
        // Cho phép tất cả các header được gửi lên
        configuration.allowedHeaders = listOf("*")
        // Cho phép gửi kèm cookie hoặc thông tin xác thực nếu có
        configuration.allowCredentials = true

        // Đăng ký cấu hình CORS áp dụng cho tất cả các đường dẫn API
        val source = org.springframework.web.cors.UrlBasedCorsConfigurationSource()
        source.registerCorsConfiguration("/**", configuration)
        return source
    }

    // Cấu hình chuỗi lọc bảo mật (Security Filter Chain) cho các yêu cầu HTTP:
    // - Tắt CSRF (vì API RESTful dùng JWT, không dùng Session Cookie nên không sợ CSRF).
    // - Bật CORS để cho phép ứng dụng Flutter gọi API.
    // - Tắt X-Frame-Options để hỗ trợ hiển thị xem trước PDF trên web.
    // - Mở quyền truy cập tự do vào các API xác thực tài khoản và tài liệu.
    @Bean
    fun filterChain(http: HttpSecurity): SecurityFilterChain {
        http
            // Tắt kiểm tra CSRF token cho các API không trạng thái (stateless REST API)
            .csrf { it.disable() }
            // Kích hoạt CORS sử dụng cấu hình chi tiết phía trên
            .cors { it.configurationSource(corsConfigurationSource()) }
            // Không lưu session trên server (stateless JWT)
            .sessionManagement { it.sessionCreationPolicy(SessionCreationPolicy.STATELESS) }
            // Tắt header X-Frame-Options để cho phép trình duyệt hiển thị PDF nhúng
            .headers { headers ->
                headers.frameOptions { it.disable() }
            }
            // Trả về JSON UTF-8 chuẩn cho 401 (chưa đăng nhập / token hết hạn) và 403 (không đủ quyền)
            .exceptionHandling { ex ->
                ex.authenticationEntryPoint { _, response, _ ->
                    response.status = HttpServletResponse.SC_UNAUTHORIZED
                    response.characterEncoding = StandardCharsets.UTF_8.name()
                    response.contentType = MediaType.APPLICATION_JSON_VALUE
                    response.writer.write(
                        objectMapper.writeValueAsString(
                            ApiResponse(false, "Phiên đăng nhập không hợp lệ hoặc đã hết hạn!")
                        )
                    )
                }
                ex.accessDeniedHandler { _, response, _ ->
                    response.status = HttpServletResponse.SC_FORBIDDEN
                    response.characterEncoding = StandardCharsets.UTF_8.name()
                    response.contentType = MediaType.APPLICATION_JSON_VALUE
                    response.writer.write(
                        objectMapper.writeValueAsString(
                            ApiResponse(false, "Bạn không có quyền thực hiện thao tác này!")
                        )
                    )
                }
            }
            // Cấu hình phân quyền theo đường dẫn URL
            .authorizeHttpRequests { auth ->
                // Preflight CORS
                auth.requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()
                // Cho phép tất cả mọi người truy cập các route auth
                auth.requestMatchers("/api/auth/**").permitAll()
                // Cho phép truy cập file tài liệu PDF (xem/tải trên mobile & web)
                auth.requestMatchers("/api/documents/**").permitAll()
                // Phân quyền Quản trị viên (ADMIN): Tài khoản, Thông báo, Lịch sử hệ thống
                auth.requestMatchers("/api/admin/users/**").hasRole("ADMIN")
                auth.requestMatchers("/api/admin/notifications/**").hasRole("ADMIN")
                auth.requestMatchers("/api/admin/system-logs/**").hasRole("ADMIN")
                // Phân quyền Giảng viên (LECTURER): Môn học, Bài học, Tài liệu, Đề thi & Câu hỏi
                auth.requestMatchers("/api/admin/subjects/**").hasRole("LECTURER")
                auth.requestMatchers("/api/admin/lessons/**").hasRole("LECTURER")
                auth.requestMatchers("/api/admin/documents/**").hasRole("LECTURER")
                auth.requestMatchers("/api/admin/exams/**").hasRole("LECTURER")
                // Các route /api/admin/** khác yêu cầu ít nhất là ADMIN hoặc LECTURER
                auth.requestMatchers("/api/admin/**").hasAnyRole("ADMIN", "LECTURER")
                // Các route học viên khác giữ mở để tương thích app mobile
                auth.anyRequest().permitAll()
            }
            .addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter::class.java)
        return http.build()
    }
}
