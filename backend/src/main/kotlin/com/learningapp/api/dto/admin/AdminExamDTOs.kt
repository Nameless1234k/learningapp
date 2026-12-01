package com.learningapp.api.dto.admin

import java.util.UUID

data class AdminExamListResponse(
    val id: UUID,
    val title: String,
    val subjectId: UUID?,
    val subjectName: String,
    val totalQuestions: Int,
    val timeLimit: Int, // tính theo phút
    val createdAt: String
)

data class QuestionOptionDTO(
    val id: UUID? = null,
    val optionKey: String, // 'A', 'B', 'C', 'D'
    val content: String,
    val isCorrect: Boolean
)

data class QuestionDTO(
    val id: UUID? = null,
    val lessonId: UUID? = null,
    val lessonTitle: String? = null,
    val content: String,
    val explanation: String? = null,
    val order: Int = 1,
    val options: List<QuestionOptionDTO> = emptyList()
)

data class AdminExamDetailResponse(
    val id: UUID,
    val title: String,
    val subjectId: UUID?,
    val subjectName: String,
    val timeLimit: Int,
    val totalQuestions: Int,
    val createdAt: String,
    val questions: List<QuestionDTO>
)

data class CreateOrUpdateExamRequest(
    val title: String,
    val subjectId: UUID,
    val timeLimit: Int,
    val questions: List<QuestionDTO>
)
