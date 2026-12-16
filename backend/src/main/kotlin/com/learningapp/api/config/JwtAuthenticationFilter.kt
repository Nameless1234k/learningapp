package com.learningapp.api.config

import com.learningapp.api.repository.UserRepository
import com.learningapp.api.util.JwtUtil
import jakarta.servlet.FilterChain
import jakarta.servlet.http.HttpServletRequest
import jakarta.servlet.http.HttpServletResponse
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken
import org.springframework.security.core.authority.SimpleGrantedAuthority
import org.springframework.security.core.context.SecurityContextHolder
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource
import org.springframework.stereotype.Component
import org.springframework.web.filter.OncePerRequestFilter

/**
 * Filter kiểm tra JWT Bearer Token trên mỗi HTTP Request,
 * tải thông tin User mới nhất từ Database để đảm bảo kiểm tra đúng trạng thái isActive và role hiện hành.
 */
@Component
class JwtAuthenticationFilter(
    private val jwtUtil: JwtUtil,
    private val userRepository: UserRepository
) : OncePerRequestFilter() {

    override fun doFilterInternal(
        request: HttpServletRequest,
        response: HttpServletResponse,
        filterChain: FilterChain
    ) {
        val authHeader = request.getHeader("Authorization")
        if (authHeader != null && authHeader.startsWith("Bearer ", ignoreCase = true)) {
            val token = authHeader.substring(7).trim()
            if (token.isNotEmpty() && jwtUtil.validateToken(token)) {
                val email = jwtUtil.extractEmail(token)
                if (!email.isNullOrBlank() && SecurityContextHolder.getContext().authentication == null) {
                    val user = userRepository.findByEmail(email)
                    if (user != null && user.isActive) {
                        val roleUpper = user.role.trim().uppercase()
                        val authority = SimpleGrantedAuthority("ROLE_$roleUpper")
                        val authentication = UsernamePasswordAuthenticationToken(
                            user,
                            null,
                            listOf(authority)
                        )
                        authentication.details = WebAuthenticationDetailsSource().buildDetails(request)
                        SecurityContextHolder.getContext().authentication = authentication
                    }
                }
            }
        }
        filterChain.doFilter(request, response)
    }
}
