package com.learningapp.api.entity

import jakarta.persistence.*
import java.time.LocalDateTime
import java.util.UUID

@Entity
@Table(name = "quiz_sets")
data class QuizSet(
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    val id: UUID? = null,

    @Column(name = "subject_id")
    var subjectId: UUID? = null,

    @Column(name = "title", nullable = false, length = 255)
    var title: String,

    @Column(name = "total_questions", nullable = false)
    var totalQuestions: Int = 0,

    @Column(name = "time_limit", nullable = false)
    var timeLimit: Int = 20, // Thời gian làm bài tính theo phút (Màn 18 nhập theo phút)

    @Column(name = "created_at", nullable = false, updatable = false)
    var createdAt: LocalDateTime = LocalDateTime.now(),

    @Column(name = "created_by")
    var createdBy: UUID? = null,

    @Column(name = "updated_by")
    var updatedBy: UUID? = null
)
