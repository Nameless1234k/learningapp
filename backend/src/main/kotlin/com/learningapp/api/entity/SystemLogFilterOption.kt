package com.learningapp.api.entity

import jakarta.persistence.*
import java.time.LocalDateTime
import java.util.UUID

/**
 * [TÊN FILE]: SystemLogFilterOption.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/entity/SystemLogFilterOption.kt
 * [TẦNG KIẾN TRÚC]: Entity Layer (JPA Mapping)
 * [MỤC ĐÍCH]: Ánh xạ bảng 'system_log_filter_options' lưu cấu hình bộ lọc Lịch sử hệ thống
 *             (MODULE, ACTION, ROLE, STATUS) trong PostgreSQL để mở rộng trực tiếp qua DB.
 */
@Entity
@Table(
    name = "system_log_filter_options",
    uniqueConstraints = [
        UniqueConstraint(
            name = "uq_system_log_filter_category_code",
            columnNames = ["category", "code"]
        )
    ]
)
data class SystemLogFilterOption(
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    val id: UUID? = null,

    @Column(name = "category", nullable = false, length = 30)
    var category: String,

    @Column(name = "code", nullable = false, length = 50)
    var code: String,

    @Column(name = "label", nullable = false, length = 150)
    var label: String,

    @Column(name = "display_order", nullable = false)
    var displayOrder: Int = 0,

    @Column(name = "is_active", nullable = false)
    var isActive: Boolean = true,

    @Column(name = "created_at", nullable = false, updatable = false)
    var createdAt: LocalDateTime = LocalDateTime.now()
)
