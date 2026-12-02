package com.learningapp.api.dto.practice

import java.time.LocalDateTime
import java.util.UUID

data class PracticeExamItemDTO(
    val id: UUID,
    val title: String,
    val subjectId: UUID?,
    val subjectName: String,
    val totalQuestions: Int,
    val timeLimit: Int, // Số phút
    val isCompleted: Boolean,
    val highestScore: Int?, // Điểm cao nhất thang 100
    val statusText: String // "70 điểm cao nhất" hoặc "chưa làm"
)

data class PracticeDashboardResponse(
    val featuredExam: PracticeExamItemDTO?,
    val exams: List<PracticeExamItemDTO>
)

data class PracticeOptionDTO(
    val id: UUID,
    val optionKey: String, // 'A', 'B', 'C', 'D'
    val content: String,
    val isCorrect: Boolean
)

data class PracticeQuestionDTO(
    val id: UUID,
    val order: Int,
    val content: String,
    val lessonId: UUID? = null,
    val lessonTitle: String? = null,
    val explanation: String? = null,
    val options: List<PracticeOptionDTO>
)

data class PracticePlayQuizResponse(
    val id: UUID,
    val title: String,
    val subjectName: String,
    val totalQuestions: Int,
    val timeLimit: Int,
    val questions: List<PracticeQuestionDTO>
)

data class SubmitAnswerItem(
    val questionId: UUID,
    val selectedOptionId: UUID?
)

data class SubmitQuizRequest(
    val quizSetId: UUID,
    val timeSpentSeconds: Int? = null,
    val answers: List<SubmitAnswerItem>
)

data class QuizAttemptSummaryDTO(
    val attemptId: UUID,
    val score: Int,
    val correctCount: Int,
    val totalQuestions: Int,
    val timeSpentSeconds: Int? = null,
    val submittedAt: LocalDateTime? = null
)

data class QuizResultResponse(
    val attemptId: UUID,
    val score: Int,
    val correctCount: Int,
    val totalQuestions: Int,
    val timeSpentSeconds: Int? = null,
    val submittedAt: LocalDateTime? = null,
    val quizTitle: String,
    val summaryText: String,
    val questions: List<PracticeQuestionDTO> = emptyList(),
    val userAnswers: Map<UUID, UUID?> = emptyMap()
)
