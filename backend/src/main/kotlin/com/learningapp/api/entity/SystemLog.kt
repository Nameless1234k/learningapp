package com.learningapp.api.entity

import jakarta.persistence.*
import java.time.LocalDateTime
import java.util.UUID

/**
 * Thực thể ánh xạ bảng 'system_logs' lưu lịch sử hoạt động (Audit Log) toàn hệ thống.
 */
@Entity
@Table(name = "system_logs")
data class SystemLog(
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    val id: UUID? = null,

    @Column(name = "actor_id")
    var actorId: UUID? = null,

    @Column(name = "actor_email", length = 255)
    var actorEmail: String? = null,

    @Column(name = "actor_name", length = 150)
    var actorName: String? = null,

    @Column(name = "actor_role", length = 20)
    var actorRole: String? = null,

    @Column(name = "module", nullable = false, length = 50)
    var module: String,

    @Column(name = "action", nullable = false, length = 50)
    var action: String,

    @Column(name = "target_type", length = 50)
    var targetType: String? = null,

    @Column(name = "target_id")
    var targetId: UUID? = null,

    @Column(name = "target_label", length = 255)
    var targetLabel: String? = null,

    @Column(name = "description", nullable = false, columnDefinition = "TEXT")
    var description: String,

    @Column(name = "metadata", columnDefinition = "TEXT")
    var metadata: String? = null,

    @Column(name = "ip_address", length = 45)
    var ipAddress: String? = null,

    @Column(name = "status", nullable = false, length = 20)
    var status: String = "SUCCESS",

    @Column(name = "created_at", nullable = false, updatable = false)
    var createdAt: LocalDateTime = LocalDateTime.now()
)
