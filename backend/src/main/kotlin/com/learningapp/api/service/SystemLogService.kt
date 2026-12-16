package com.learningapp.api.service

import com.learningapp.api.dto.admin.SystemLogDTO
import com.learningapp.api.dto.admin.SystemLogFilterOptionDTO
import com.learningapp.api.dto.admin.SystemLogFiltersResponse
import com.learningapp.api.dto.admin.SystemLogPageResponse
import com.learningapp.api.entity.SystemLog
import com.learningapp.api.entity.User
import com.learningapp.api.repository.SystemLogFilterOptionRepository
import com.learningapp.api.repository.SystemLogRepository
import com.learningapp.api.util.SecurityContextHelper
import jakarta.persistence.criteria.Predicate
import org.springframework.data.domain.PageRequest
import org.springframework.data.domain.Sort
import org.springframework.data.jpa.domain.Specification
import org.springframework.stereotype.Service
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter
import java.util.UUID

@Service
class SystemLogService(
    private val systemLogRepository: SystemLogRepository,
    private val systemLogFilterOptionRepository: SystemLogFilterOptionRepository
) {
    private val dateTimeFormatter = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")

    /**
     * Ghi nhận 1 bản ghi lịch sử hoạt động hệ thống.
     * Tự động trích xuất thông tin người thao tác từ SecurityContext nếu không truyền actorOverride.
     */
    fun recordLog(
        module: String,
        action: String,
        description: String,
        targetType: String? = null,
        targetId: UUID? = null,
        targetLabel: String? = null,
        metadata: String? = null,
        status: String = "SUCCESS",
        actorOverride: User? = null,
        actorEmailOverride: String? = null,
        actorNameOverride: String? = null,
        actorRoleOverride: String? = null
    ): SystemLog {
        val currentUser = actorOverride ?: SecurityContextHelper.getCurrentUser()
        val fullNameFromUser = currentUser?.let { "${it.lastName} ${it.firstName}".trim() }
        val normalizedStatus = if (status.equals("FAILED", ignoreCase = true)) "FAILED" else "SUCCESS"

        val log = SystemLog(
            actorId = currentUser?.id,
            actorEmail = (actorEmailOverride ?: currentUser?.email)?.trim()?.take(255),
            actorName = (actorNameOverride ?: fullNameFromUser)?.trim()?.take(150),
            actorRole = (actorRoleOverride ?: currentUser?.role ?: "SYSTEM").trim().uppercase().take(20),
            module = module.trim().uppercase().take(50),
            action = action.trim().uppercase().take(50),
            targetType = targetType?.trim()?.uppercase()?.take(50),
            targetId = targetId,
            targetLabel = targetLabel?.trim()?.take(255),
            description = description.trim().ifEmpty { "$module - $action" },
            metadata = metadata,
            ipAddress = SecurityContextHelper.getCurrentClientIp()?.take(45),
            status = normalizedStatus,
            createdAt = LocalDateTime.now()
        )
        return systemLogRepository.save(log)
    }

    /**
     * Truy vấn danh sách lịch sử hệ thống có lọc đa điều kiện và phân trang.
     */
    fun getLogs(
        keyword: String? = null,
        module: String? = null,
        action: String? = null,
        actorRole: String? = null,
        status: String? = null,
        fromDate: String? = null,
        toDate: String? = null,
        page: Int = 0,
        size: Int = 20
    ): SystemLogPageResponse {
        val safePage = if (page < 0) 0 else page
        val safeSize = size.coerceIn(1, 100)

        val parsedFrom = parseStartOfDay(fromDate)
        val parsedTo = parseEndOfDay(toDate)

        val spec = Specification<SystemLog> { root, _, cb ->
            val predicates = mutableListOf<Predicate>()

            if (!keyword.isNullOrBlank()) {
                val pattern = "%${keyword.trim().lowercase()}%"
                predicates.add(
                    cb.or(
                        cb.like(cb.lower(root.get("actorEmail")), pattern),
                        cb.like(cb.lower(root.get("actorName")), pattern),
                        cb.like(cb.lower(root.get("targetLabel")), pattern),
                        cb.like(cb.lower(root.get("description")), pattern)
                    )
                )
            }

            if (!module.isNullOrBlank() && !module.equals("ALL", ignoreCase = true)) {
                predicates.add(cb.equal(cb.upper(root.get("module")), module.trim().uppercase()))
            }

            if (!action.isNullOrBlank() && !action.equals("ALL", ignoreCase = true)) {
                predicates.add(cb.equal(cb.upper(root.get("action")), action.trim().uppercase()))
            }

            if (!actorRole.isNullOrBlank() && !actorRole.equals("ALL", ignoreCase = true)) {
                predicates.add(cb.equal(cb.upper(root.get("actorRole")), actorRole.trim().uppercase()))
            }

            if (!status.isNullOrBlank() && !status.equals("ALL", ignoreCase = true)) {
                predicates.add(cb.equal(cb.upper(root.get("status")), status.trim().uppercase()))
            }

            if (parsedFrom != null) {
                predicates.add(cb.greaterThanOrEqualTo(root.get("createdAt"), parsedFrom))
            }

            if (parsedTo != null) {
                predicates.add(cb.lessThanOrEqualTo(root.get("createdAt"), parsedTo))
            }

            cb.and(*predicates.toTypedArray())
        }

        val pageable = PageRequest.of(safePage, safeSize, Sort.by(Sort.Direction.DESC, "createdAt"))
        val pageResult = systemLogRepository.findAll(spec, pageable)

        return SystemLogPageResponse(
            items = pageResult.content.map { toDTO(it) },
            page = pageResult.number,
            size = pageResult.size,
            totalElements = pageResult.totalElements,
            totalPages = pageResult.totalPages
        )
    }

    fun getFilterOptions(): SystemLogFiltersResponse {
        val groupedOptions = systemLogFilterOptionRepository
            .findByIsActiveTrueOrderByDisplayOrderAscCreatedAtAsc()
            .groupBy { it.category.trim().uppercase() }

        fun buildOptions(category: String, allLabel: String): List<SystemLogFilterOptionDTO> {
            val items = groupedOptions[category].orEmpty()
                .map { SystemLogFilterOptionDTO(it.code, it.label) }
            return listOf(SystemLogFilterOptionDTO("ALL", allLabel)) + items
        }

        return SystemLogFiltersResponse(
            modules = buildOptions("MODULE", "Tất cả phân hệ"),
            actions = buildOptions("ACTION", "Tất cả hành động"),
            roles = buildOptions("ROLE", "Tất cả vai trò"),
            statuses = buildOptions("STATUS", "Tất cả trạng thái")
        )
    }

    private fun parseStartOfDay(raw: String?): LocalDateTime? {
        val trimmed = raw?.trim() ?: return null
        if (trimmed.isEmpty()) return null
        return try {
            LocalDate.parse(trimmed).atStartOfDay()
        } catch (_: Exception) {
            throw IllegalArgumentException("Định dạng ngày bắt đầu không hợp lệ (yyyy-MM-dd): $trimmed")
        }
    }

    private fun parseEndOfDay(raw: String?): LocalDateTime? {
        val trimmed = raw?.trim() ?: return null
        if (trimmed.isEmpty()) return null
        return try {
            LocalDate.parse(trimmed).atTime(23, 59, 59, 999_999_999)
        } catch (_: Exception) {
            throw IllegalArgumentException("Định dạng ngày kết thúc không hợp lệ (yyyy-MM-dd): $trimmed")
        }
    }

    private fun toDTO(log: SystemLog): SystemLogDTO {
        return SystemLogDTO(
            id = log.id!!,
            actorId = log.actorId,
            actorEmail = log.actorEmail,
            actorName = log.actorName,
            actorRole = log.actorRole,
            module = log.module,
            action = log.action,
            targetType = log.targetType,
            targetId = log.targetId,
            targetLabel = log.targetLabel,
            description = log.description,
            metadata = log.metadata,
            ipAddress = log.ipAddress,
            status = log.status,
            createdAt = log.createdAt.format(dateTimeFormatter)
        )
    }
}
