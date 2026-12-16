package com.learningapp.api.util

import com.learningapp.api.entity.User
import org.springframework.security.core.context.SecurityContextHolder
import org.springframework.web.context.request.RequestContextHolder
import org.springframework.web.context.request.ServletRequestAttributes
import java.util.UUID

/**
 * Tiện ích lấy thông tin người dùng hiện tại từ SecurityContext (sau khi JWT Filter xác thực)
 * và trích xuất địa chỉ IP của request phục vụ lưu Audit Log & truy vết created_by/updated_by.
 */
object SecurityContextHelper {

    fun getCurrentUser(): User? {
        val principal = SecurityContextHolder.getContext().authentication?.principal
        return principal as? User
    }

    fun getCurrentUserId(): UUID? = getCurrentUser()?.id

    fun getCurrentClientIp(): String? {
        val attrs = RequestContextHolder.getRequestAttributes() as? ServletRequestAttributes ?: return null
        val request = attrs.request
        val forwarded = request.getHeader("X-Forwarded-For")
            ?.split(",")
            ?.firstOrNull()
            ?.trim()
            ?.takeIf { it.isNotEmpty() }
        if (forwarded != null) return forwarded
        val realIp = request.getHeader("X-Real-IP")?.trim()?.takeIf { it.isNotEmpty() }
        return realIp ?: request.remoteAddr
    }
}
