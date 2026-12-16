package com.learningapp.api.dto.admin

import java.util.UUID

data class SystemLogDTO(
    val id: UUID,
    val actorId: UUID?,
    val actorEmail: String?,
    val actorName: String?,
    val actorRole: String?,
    val module: String,
    val action: String,
    val targetType: String?,
    val targetId: UUID?,
    val targetLabel: String?,
    val description: String,
    val metadata: String?,
    val ipAddress: String?,
    val status: String,
    val createdAt: String
)

data class SystemLogPageResponse(
    val items: List<SystemLogDTO>,
    val page: Int,
    val size: Int,
    val totalElements: Long,
    val totalPages: Int
)

data class SystemLogFilterOptionDTO(
    val value: String,
    val label: String
)

data class SystemLogFiltersResponse(
    val modules: List<SystemLogFilterOptionDTO>,
    val actions: List<SystemLogFilterOptionDTO>,
    val roles: List<SystemLogFilterOptionDTO>,
    val statuses: List<SystemLogFilterOptionDTO>
)
