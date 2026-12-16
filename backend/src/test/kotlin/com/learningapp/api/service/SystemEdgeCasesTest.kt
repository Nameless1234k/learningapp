package com.learningapp.api.service

import com.learningapp.api.dto.admin.CreateOrUpdateExamRequest
import com.learningapp.api.dto.admin.QuestionDTO
import com.learningapp.api.dto.admin.QuestionOptionDTO
import com.learningapp.api.dto.practice.SubmitAnswerItem
import com.learningapp.api.dto.practice.SubmitQuizRequest
import com.learningapp.api.entity.*
import com.learningapp.api.repository.*
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows
import org.junit.jupiter.api.extension.ExtendWith
import org.mockito.ArgumentMatchers.any
import org.mockito.InjectMocks
import org.mockito.Mock
import org.mockito.Mockito.`when`
import org.mockito.Mockito.verify
import org.mockito.junit.jupiter.MockitoExtension
import java.time.LocalDateTime
import java.util.Optional
import java.util.UUID

@ExtendWith(MockitoExtension::class)
class SystemEdgeCasesTest {

    @Mock private lateinit var quizSetRepository: QuizSetRepository
    @Mock private lateinit var questionRepository: QuestionRepository
    @Mock private lateinit var questionOptionRepository: QuestionOptionRepository
    @Mock private lateinit var quizSetQuestionRepository: QuizSetQuestionRepository
    @Mock private lateinit var quizAttemptRepository: QuizAttemptRepository
    @Mock private lateinit var quizAnswerRepository: QuizAnswerRepository
    @Mock private lateinit var subjectRepository: SubjectRepository
    @Mock private lateinit var lessonRepository: LessonRepository
    @Mock private lateinit var documentRepository: DocumentRepository
    @Mock private lateinit var systemLogService: SystemLogService

    @InjectMocks private lateinit var adminExamService: AdminExamService
    @InjectMocks private lateinit var adminSubjectService: AdminSubjectService
    @InjectMocks private lateinit var practiceService: PracticeService

    // =========================================================================
    // 1. KIỂM THỬ CÁC ĐIỀU KIỆN BIÊN CỦA ADMIN EXAM SERVICE
    // =========================================================================

    @Test
    @DisplayName("EDGE-01: AdminExamService bắt lỗi tiêu đề vượt quá 255 ký tự")
    fun testCreateExam_TitleTooLong() {
        val subjectId = UUID.randomUUID()
        val longTitle = "A".repeat(256)
        val request = CreateOrUpdateExamRequest(
            title = longTitle,
            subjectId = subjectId,
            timeLimit = 20,
            questions = listOf(
                QuestionDTO(
                    content = "Câu hỏi?",
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "Đúng", isCorrect = true),
                        QuestionOptionDTO(optionKey = "B", content = "Sai", isCorrect = false)
                    )
                )
            )
        )

        val ex = assertThrows<IllegalArgumentException> {
            adminExamService.createExam(request)
        }
        assertTrue(ex.message!!.contains("không được vượt quá 255 ký tự"))
    }

    @Test
    @DisplayName("EDGE-02: AdminExamService bắt lỗi khi câu hỏi có nhiều hơn 1 đáp án đúng")
    fun testCreateExam_MultipleCorrectOptions() {
        val subjectId = UUID.randomUUID()
        `when`(subjectRepository.existsById(subjectId)).thenReturn(true)

        val request = CreateOrUpdateExamRequest(
            title = "Đề thi thử",
            subjectId = subjectId,
            timeLimit = 20,
            questions = listOf(
                QuestionDTO(
                    content = "Câu hỏi có 2 đáp án đúng?",
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "Đáp án A", isCorrect = true),
                        QuestionOptionDTO(optionKey = "B", content = "Đáp án B", isCorrect = true)
                    )
                )
            )
        )

        val ex = assertThrows<IllegalArgumentException> {
            adminExamService.createExam(request)
        }
        assertTrue(ex.message!!.contains("chỉ được phép có đúng 1 đáp án chính xác"))
    }

    @Test
    @DisplayName("EDGE-03: AdminExamService bắt lỗi khi đáp án có nội dung để trống")
    fun testCreateExam_BlankOptionContent() {
        val subjectId = UUID.randomUUID()
        `when`(subjectRepository.existsById(subjectId)).thenReturn(true)

        val request = CreateOrUpdateExamRequest(
            title = "Đề thi thử",
            subjectId = subjectId,
            timeLimit = 20,
            questions = listOf(
                QuestionDTO(
                    content = "Nội dung câu 1",
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "   ", isCorrect = true),
                        QuestionOptionDTO(optionKey = "B", content = "Hợp lệ", isCorrect = false)
                    )
                )
            )
        )

        val ex = assertThrows<IllegalArgumentException> {
            adminExamService.createExam(request)
        }
        assertTrue(ex.message!!.contains("không được để trống nội dung"))
    }

    @Test
    @DisplayName("EDGE-04: AdminExamService bắt lỗi khi bài học liên kết không tồn tại")
    fun testCreateExam_NonExistentLessonId() {
        val subjectId = UUID.randomUUID()
        val nonExistentLessonId = UUID.randomUUID()
        `when`(subjectRepository.existsById(subjectId)).thenReturn(true)
        `when`(lessonRepository.existsById(nonExistentLessonId)).thenReturn(false)

        val request = CreateOrUpdateExamRequest(
            title = "Đề thi thử",
            subjectId = subjectId,
            timeLimit = 20,
            questions = listOf(
                QuestionDTO(
                    lessonId = nonExistentLessonId,
                    content = "Câu hỏi gắn bài không tồn tại",
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "A", isCorrect = true),
                        QuestionOptionDTO(optionKey = "B", content = "B", isCorrect = false)
                    )
                )
            )
        )

        val ex = assertThrows<IllegalArgumentException> {
            adminExamService.createExam(request)
        }
        assertTrue(ex.message!!.contains("không tồn tại"))
    }

    // =========================================================================
    // 2. KIỂM THỬ ĐIỀU KIỆN BIÊN CỦA ADMIN SUBJECT SERVICE
    // =========================================================================

    @Test
    @DisplayName("EDGE-05: AdminSubjectService chặn xóa môn học nếu vẫn còn câu hỏi trắc nghiệm thuộc môn")
    fun testDeleteSubject_BlockedByQuestions() {
        val subjectId = UUID.randomUUID()
        `when`(subjectRepository.existsById(subjectId)).thenReturn(true)
        `when`(lessonRepository.countBySubjectId(subjectId)).thenReturn(0L)
        `when`(questionRepository.countBySubjectId(subjectId)).thenReturn(15L) // có 15 câu hỏi thuộc môn

        val ex = assertThrows<IllegalArgumentException> {
            adminSubjectService.deleteSubject(subjectId)
        }
        assertTrue(ex.message!!.contains("15 câu hỏi trắc nghiệm đang thuộc về môn"))
    }

    // =========================================================================
    // 3. KIỂM THỬ ĐIỀU KIỆN BIÊN CỦA PRACTICE SERVICE (NỘP BÀI, CHẤM ĐIỂM)
    // =========================================================================

    @Test
    @DisplayName("EDGE-06: PracticeService submitQuiz xử lý câu chưa làm (null selectedOptionId) tính là sai an toàn")
    fun testSubmitQuiz_UnansweredQuestionsHandledSafely() {
        val userId = UUID.randomUUID()
        val quizSetId = UUID.randomUUID()
        val q1Id = UUID.randomUUID()
        val q2Id = UUID.randomUUID()
        val correctOptQ1 = UUID.randomUUID()
        val correctOptQ2 = UUID.randomUUID()

        val quizSet = QuizSet(
            id = quizSetId,
            title = "Đề kiểm tra",
            totalQuestions = 2,
            timeLimit = 15
        )
        `when`(quizSetRepository.findById(quizSetId)).thenReturn(Optional.of(quizSet))

        val setQ1 = QuizSetQuestion(quizSetId = quizSetId, questionId = q1Id, questionOrder = 1)
        val setQ2 = QuizSetQuestion(quizSetId = quizSetId, questionId = q2Id, questionOrder = 2)
        `when`(quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(quizSetId))
            .thenReturn(listOf(setQ1, setQ2))

        val opt1 = QuestionOption(id = correctOptQ1, questionId = q1Id, optionKey = "A", content = "Đúng 1", isCorrect = true)
        val opt2 = QuestionOption(id = correctOptQ2, questionId = q2Id, optionKey = "B", content = "Đúng 2", isCorrect = true)
        `when`(questionOptionRepository.findByQuestionIdIn(listOf(q1Id, q2Id)))
            .thenReturn(listOf(opt1, opt2))

        val savedAttempt = QuizAttempt(
            id = UUID.randomUUID(),
            userId = userId,
            quizSetId = quizSetId,
            score = java.math.BigDecimal(50),
            correctCount = 1,
            totalQuestions = 2
        )
        `when`(quizAttemptRepository.save(any(QuizAttempt::class.java))).thenReturn(savedAttempt)

        // Học sinh làm câu 1 đúng, câu 2 chưa làm (selectedOptionId = null)
        val request = SubmitQuizRequest(
            quizSetId = quizSetId,
            timeSpentSeconds = 60,
            answers = listOf(
                SubmitAnswerItem(questionId = q1Id, selectedOptionId = correctOptQ1),
                SubmitAnswerItem(questionId = q2Id, selectedOptionId = null)
            )
        )

        val result = practiceService.submitQuiz(userId, request)

        assertNotNull(result)
        assertEquals(1, result.correctCount)
        assertEquals(2, result.totalQuestions)
        assertEquals(50, result.score)
    }

    @Test
    @DisplayName("EDGE-07: PracticeService submitQuiz tự động lọc câu hỏi trùng lặp trong request để chống lỗi DB")
    fun testSubmitQuiz_DeduplicatesDuplicateAnswersInRequest() {
        val userId = UUID.randomUUID()
        val quizSetId = UUID.randomUUID()
        val q1Id = UUID.randomUUID()
        val correctOptQ1 = UUID.randomUUID()

        val quizSet = QuizSet(
            id = quizSetId,
            title = "Đề 1 câu",
            totalQuestions = 1,
            timeLimit = 10
        )
        `when`(quizSetRepository.findById(quizSetId)).thenReturn(Optional.of(quizSet))

        val setQ1 = QuizSetQuestion(quizSetId = quizSetId, questionId = q1Id, questionOrder = 1)
        `when`(quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(quizSetId))
            .thenReturn(listOf(setQ1))

        val opt1 = QuestionOption(id = correctOptQ1, questionId = q1Id, optionKey = "A", content = "Đúng", isCorrect = true)
        `when`(questionOptionRepository.findByQuestionIdIn(listOf(q1Id))).thenReturn(listOf(opt1))

        val savedAttempt = QuizAttempt(
            id = UUID.randomUUID(),
            userId = userId,
            quizSetId = quizSetId,
            score = java.math.BigDecimal(100),
            correctCount = 1,
            totalQuestions = 1
        )
        `when`(quizAttemptRepository.save(any(QuizAttempt::class.java))).thenReturn(savedAttempt)

        // Client gửi lặp lại 2 lần câu 1
        val request = SubmitQuizRequest(
            quizSetId = quizSetId,
            timeSpentSeconds = 40,
            answers = listOf(
                SubmitAnswerItem(questionId = q1Id, selectedOptionId = correctOptQ1),
                SubmitAnswerItem(questionId = q1Id, selectedOptionId = correctOptQ1)
            )
        )

        val result = practiceService.submitQuiz(userId, request)

        assertNotNull(result)
        assertEquals(1, result.correctCount)
        assertEquals(100, result.score)
    }

    @Test
    @DisplayName("EDGE-08: AdminExamService bulkDeleteExams thực hiện Cascade Delete thành công cho đề có nhiều lượt làm bài")
    fun testBulkDeleteExams_CascadeDeleteSuccess() {
        val exam1Id = UUID.randomUUID()
        val exam2Id = UUID.randomUUID()
        val qId1 = UUID.randomUUID()
        val attemptId1 = UUID.randomUUID()

        val setQ1 = QuizSetQuestion(quizSetId = exam1Id, questionId = qId1, questionOrder = 1)
        `when`(quizSetQuestionRepository.findByQuizSetIdIn(listOf(exam1Id, exam2Id))).thenReturn(listOf(setQ1))

        val attempt1 = QuizAttempt(id = attemptId1, userId = UUID.randomUUID(), quizSetId = exam1Id)
        `when`(quizAttemptRepository.findByQuizSetIdIn(listOf(exam1Id, exam2Id))).thenReturn(listOf(attempt1))
        `when`(quizSetQuestionRepository.existsByQuestionId(qId1)).thenReturn(false)

        val response = adminExamService.bulkDeleteExams(listOf(exam1Id, exam2Id))

        assertTrue(response.success)
        assertEquals("Đã xóa 2 đề thi thành công!", response.message)

        // Xác minh toàn bộ chuỗi cascade delete đã được kích hoạt
        verify(quizAnswerRepository).deleteByAttemptIdIn(listOf(attemptId1))
        verify(quizAttemptRepository).deleteByQuizSetIdIn(listOf(exam1Id, exam2Id))
        verify(quizSetQuestionRepository).deleteByQuizSetIdIn(listOf(exam1Id, exam2Id))
        verify(quizSetRepository).deleteAllById(listOf(exam1Id, exam2Id))
        verify(quizAnswerRepository).deleteByQuestionId(qId1)
        verify(questionOptionRepository).deleteByQuestionId(qId1)
        verify(questionRepository).deleteById(qId1)
    }
}
