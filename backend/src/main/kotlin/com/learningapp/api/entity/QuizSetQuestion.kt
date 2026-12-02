package com.learningapp.api.entity

import jakarta.persistence.*
import java.io.Serializable
import java.util.UUID

data class QuizSetQuestionId(
    var quizSetId: UUID? = null,
    var questionId: UUID? = null
) : Serializable

@Entity
@Table(name = "quiz_set_questions")
@IdClass(QuizSetQuestionId::class)
data class QuizSetQuestion(
    @Id
    @Column(name = "quiz_set_id", nullable = false)
    var quizSetId: UUID,

    @Id
    @Column(name = "question_id", nullable = false)
    var questionId: UUID,

    @Column(name = "question_order", nullable = false)
    var questionOrder: Int
)
