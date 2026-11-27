package com.learningapp.api.entity

import jakarta.persistence.*
import java.math.BigDecimal
import java.time.LocalDateTime
import java.util.UUID

@Entity
@Table(name = "quiz_attempts")
data class QuizAttempt(
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    val id: UUID? = null,

    @Column(name = "user_id", nullable = false)
    var userId: UUID,

    @Column(name = "quiz_set_id", nullable = false)
    var quizSetId: UUID,

    @Column(name = "started_at", nullable = false)
    var startedAt: LocalDateTime = LocalDateTime.now(),

    @Column(name = "submitted_at")
    var submittedAt: LocalDateTime? = null,

    @Column(name = "score", precision = 5, scale = 2)
    var score: BigDecimal? = null,

    @Column(name = "correct_count")
    var correctCount: Int? = null,

    @Column(name = "total_questions", nullable = false)
    var totalQuestions: Int = 0,

    @Column(name = "time_spent_seconds")
    var timeSpentSeconds: Int? = null,

    @Column(name = "status", nullable = false, length = 20)
    var status: String = "SUBMITTED"
)
