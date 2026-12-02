package com.learningapp.api.entity

import jakarta.persistence.*
import java.util.UUID

@Entity
@Table(name = "question_options")
data class QuestionOption(
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    val id: UUID? = null,

    @Column(name = "question_id", nullable = false)
    var questionId: UUID,

    @Column(name = "option_key", nullable = false, length = 1)
    var optionKey: String,

    @Column(name = "content", nullable = false, columnDefinition = "TEXT")
    var content: String,

    @Column(name = "is_correct", nullable = false)
    var isCorrect: Boolean = false
)
