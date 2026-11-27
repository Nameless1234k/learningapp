package com.learningapp.api.service

import com.learningapp.api.dto.practice.*
import com.learningapp.api.entity.QuizAnswer
import com.learningapp.api.entity.QuizAttempt
import com.learningapp.api.repository.*
import org.springframework.data.domain.Sort
import org.springframework.stereotype.Service
import org.springframework.transaction.annotation.Transactional
import java.math.BigDecimal
import java.time.LocalDateTime
import java.util.UUID
import kotlin.math.roundToInt

@Service
class PracticeService(
    private val quizSetRepository: QuizSetRepository,
    private val questionRepository: QuestionRepository,
    private val questionOptionRepository: QuestionOptionRepository,
    private val quizSetQuestionRepository: QuizSetQuestionRepository,
    private val quizAttemptRepository: QuizAttemptRepository,
    private val quizAnswerRepository: QuizAnswerRepository,
    private val subjectRepository: SubjectRepository,
    private val lessonRepository: LessonRepository
) {

    /**
     * Lấy dữ liệu cho Tab Luyện tập (Screen 11, 12, 13):
     * - Trả về banner "ĐỀ MỚI NHẤT"
     * - Danh sách đề kèm thông tin điểm cao nhất của user
     * - Hỗ trợ lọc theo: ALL, COMPLETED (Đã làm), UNCOMPLETED (Chưa làm)
     */
    fun getDashboard(userId: UUID?, filter: String?): PracticeDashboardResponse {
        val allQuizSets = quizSetRepository.findAll(Sort.by(Sort.Direction.DESC, "createdAt"))
        val subjectMap = subjectRepository.findAll().associateBy { it.id }

        // Tính map điểm cao nhất và tập hợp các đề đã làm nếu có userId
        val highestScoreMap = mutableMapOf<UUID, Int>()
        val completedSetIds = mutableSetOf<UUID>()

        if (userId != null) {
            val rawScores = quizAttemptRepository.findHighestScoresByUser(userId)
            rawScores.forEach { row ->
                val qSetId = row[0] as? UUID
                val maxScore = (row[1] as? Number)?.toInt()
                if (qSetId != null && maxScore != null) {
                    highestScoreMap[qSetId] = maxScore
                }
            }
            completedSetIds.addAll(quizAttemptRepository.findCompletedQuizSetIdsByUser(userId))
        }

        // Chuyển đổi thành Exam Item DTO
        val allExamDTOs = allQuizSets.map { qs ->
            val qId = qs.id ?: UUID.randomUUID()
            val subjectName = qs.subjectId?.let { subjectMap[it]?.name } ?: "Tổng hợp"
            val isCompleted = completedSetIds.contains(qId)
            val highestScore = highestScoreMap[qId]
            val statusText = if (isCompleted && highestScore != null) "$highestScore điểm cao nhất" else "chưa làm"

            PracticeExamItemDTO(
                id = qId,
                title = qs.title,
                subjectId = qs.subjectId,
                subjectName = subjectName,
                totalQuestions = qs.totalQuestions,
                timeLimit = qs.timeLimit,
                isCompleted = isCompleted,
                highestScore = highestScore,
                statusText = statusText
            )
        }

        // Banner Đề mới nhất luôn là đề đầu tiên (mới nhất theo createdAt DESC)
        val featuredExam = allExamDTOs.firstOrNull()

        // Lọc theo yêu cầu filter
        val filteredExams = when (filter?.trim()?.uppercase()) {
            "COMPLETED" -> allExamDTOs.filter { it.isCompleted }
            "UNCOMPLETED" -> allExamDTOs.filter { !it.isCompleted }
            else -> allExamDTOs // ALL
        }

        return PracticeDashboardResponse(
            featuredExam = featuredExam,
            exams = filteredExams
        )
    }

    /**
     * Lấy danh sách câu hỏi và các lựa chọn để học viên bắt đầu làm bài (Screen 18, 19, 20)
     */
    fun getQuizPlay(quizSetId: UUID): PracticePlayQuizResponse {
        val quizSet = quizSetRepository.findById(quizSetId).orElseThrow {
            IllegalArgumentException("Không tìm thấy đề thi với ID: $quizSetId")
        }

        val subjectName = quizSet.subjectId?.let { subjectRepository.findById(it).orElse(null)?.name } ?: "Tổng hợp"
        val setQuestions = quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(quizSetId)
        val questionIds = setQuestions.map { it.questionId }

        val questionsMap = questionRepository.findAllById(questionIds).associateBy { it.id }
        val optionsMap = questionOptionRepository.findByQuestionIdIn(questionIds).groupBy { it.questionId }

        val lessonIds = questionsMap.values.mapNotNull { it.lessonId }
        val lessonsMap = if (lessonIds.isNotEmpty()) {
            lessonRepository.findAllById(lessonIds).associateBy { it.id }
        } else {
            emptyMap()
        }

        val questionDTOs = setQuestions.map { sq ->
            val q = questionsMap[sq.questionId]
            val lesson = q?.lessonId?.let { lessonsMap[it] }
            val options = optionsMap[sq.questionId]?.sortedBy { it.optionKey } ?: emptyList()

            PracticeQuestionDTO(
                id = sq.questionId,
                order = sq.questionOrder,
                content = q?.content ?: "",
                lessonId = q?.lessonId,
                lessonTitle = lesson?.title,
                explanation = q?.explanation,
                options = options.map { opt ->
                    PracticeOptionDTO(
                        id = opt.id ?: UUID.randomUUID(),
                        optionKey = opt.optionKey,
                        content = opt.content,
                        isCorrect = opt.isCorrect
                    )
                }
            )
        }

        return PracticePlayQuizResponse(
            id = quizSet.id ?: quizSetId,
            title = quizSet.title,
            subjectName = subjectName,
            totalQuestions = quizSet.totalQuestions,
            timeLimit = quizSet.timeLimit,
            questions = questionDTOs
        )
    }

    /**
     * Nộp bài thi, chấm điểm, lưu lịch sử và trả về kết quả 
     */
    @Transactional
    fun submitQuiz(userId: UUID, request: SubmitQuizRequest): QuizResultResponse {
        val quizSet = quizSetRepository.findById(request.quizSetId).orElseThrow {
            IllegalArgumentException("Đề thi không tồn tại!")
        }

        val setQuestions = quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(request.quizSetId)
        val questionIds = setQuestions.map { it.questionId }
        val correctOptionMap = questionOptionRepository.findByQuestionIdIn(questionIds)
            .filter { it.isCorrect }
            .associateBy { it.questionId }

        var correctCount = 0
        val totalQuestions = if (quizSet.totalQuestions > 0) quizSet.totalQuestions else questionIds.size

        // 1. Kiểm tra đáp án của từng câu (lọc trùng lặp câu hỏi nếu có)
        val rawAnswers = request.answers.distinctBy { it.questionId }.map { ans ->
            val correctOption = correctOptionMap[ans.questionId]
            val isCorrect = ans.selectedOptionId != null && correctOption?.id == ans.selectedOptionId
            if (isCorrect) {
                correctCount++
            }
            ans to isCorrect
        }

        // 2. Tính điểm thang 100
        val divisor = if (totalQuestions > 0) totalQuestions else 1
        val scoreDouble = (correctCount.toDouble() / divisor.toDouble()) * 100.0
        val scoreInt = scoreDouble.roundToInt()

        // 3. Lưu bản ghi QuizAttempt
        val attempt = QuizAttempt(
            userId = userId,
            quizSetId = request.quizSetId,
            startedAt = LocalDateTime.now().minusSeconds((request.timeSpentSeconds ?: 0).toLong()),
            submittedAt = LocalDateTime.now(),
            score = BigDecimal(scoreInt),
            correctCount = correctCount,
            totalQuestions = totalQuestions,
            timeSpentSeconds = request.timeSpentSeconds,
            status = "SUBMITTED"
        )
        val savedAttempt = quizAttemptRepository.save(attempt)
        val attemptId = savedAttempt.id ?: throw IllegalStateException("Lưu kết quả bài thi thất bại!")

        // 4. Lưu danh sách QuizAnswer chi tiết
        val answerEntities = rawAnswers.map { (ans, isCorrect) ->
            QuizAnswer(
                attemptId = attemptId,
                questionId = ans.questionId,
                selectedOptionId = ans.selectedOptionId,
                isCorrect = isCorrect
            )
        }
        if (answerEntities.isNotEmpty()) {
            quizAnswerRepository.saveAll(answerEntities)
        }

        return QuizResultResponse(
            attemptId = attemptId,
            score = scoreInt,
            correctCount = correctCount,
            totalQuestions = totalQuestions,
            quizTitle = quizSet.title,
            summaryText = "Đúng $correctCount/$totalQuestions câu · ${quizSet.title}"
        )
    }
}
