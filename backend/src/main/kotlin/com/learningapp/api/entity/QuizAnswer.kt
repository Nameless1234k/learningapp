package com.learningapp.api.entity

import jakarta.persistence.*
import java.time.LocalDateTime
import java.util.UUID

@Entity
@Table(name = "quiz_answers")
data class QuizAnswer(
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    val id: UUID? = null,

    @Column(name = "attempt_id", nullable = false)
    var attemptId: UUID,

    @Column(name = "question_id", nullable = false)
    var questionId: UUID,

    @Column(name = "selected_option_id")
    var selectedOptionId: UUID? = null,

    @Column(name = "is_correct")
    var isCorrect: Boolean? = null,

    @Column(name = "answered_at", nullable = false)
    var answeredAt: LocalDateTime = LocalDateTime.now()
)
