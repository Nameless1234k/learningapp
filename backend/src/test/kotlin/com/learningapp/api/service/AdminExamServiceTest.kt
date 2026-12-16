package com.learningapp.api.service

import com.learningapp.api.dto.admin.CreateOrUpdateExamRequest
import com.learningapp.api.dto.admin.QuestionDTO
import com.learningapp.api.dto.admin.QuestionOptionDTO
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
class AdminExamServiceTest {

    @Mock
    private lateinit var quizSetRepository: QuizSetRepository

    @Mock
    private lateinit var questionRepository: QuestionRepository

    @Mock
    private lateinit var questionOptionRepository: QuestionOptionRepository

    @Mock
    private lateinit var quizSetQuestionRepository: QuizSetQuestionRepository

    @Mock
    private lateinit var subjectRepository: SubjectRepository

    @Mock
    private lateinit var lessonRepository: LessonRepository

    @Mock
    private lateinit var quizAnswerRepository: QuizAnswerRepository

    @Mock
    private lateinit var quizAttemptRepository: QuizAttemptRepository

    @Mock
    private lateinit var systemLogService: SystemLogService

    @InjectMocks
    private lateinit var adminExamService: AdminExamService

    @Test
    @DisplayName("TC-EXAM-01 - Tạo đề thi thành công với đầy đủ câu hỏi và 4 phương án")
    fun testCreateExam_Success() {
        val subjectId = UUID.randomUUID()
        val lessonId = UUID.randomUUID()
        val quizSetId = UUID.randomUUID()
        val questionId = UUID.randomUUID()

        val subject = Subject(id = subjectId, code = "TRIET_HOC", name = "Triết học Mác - Lênin")
        `when`(subjectRepository.existsById(subjectId)).thenReturn(true)
        `when`(subjectRepository.findById(subjectId)).thenReturn(Optional.of(subject))
        `when`(lessonRepository.existsById(lessonId)).thenReturn(true)

        val request = CreateOrUpdateExamRequest(
            title = "Đề ôn tập Triết học Mác - Lênin",
            subjectId = subjectId,
            timeLimit = 20,
            questions = listOf(
                QuestionDTO(
                    lessonId = lessonId,
                    content = "Triết học ra đời vào thời gian nào?",
                    order = 1,
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "Thế kỷ VIII - VI TCN", isCorrect = true),
                        QuestionOptionDTO(optionKey = "B", content = "Thế kỷ X TCN", isCorrect = false),
                        QuestionOptionDTO(optionKey = "C", content = "Thế kỷ I SCN", isCorrect = false),
                        QuestionOptionDTO(optionKey = "D", content = "Thế kỷ XIX", isCorrect = false)
                    )
                )
            )
        )

        val savedQuizSet = QuizSet(
            id = quizSetId,
            subjectId = subjectId,
            title = request.title,
            totalQuestions = 1,
            timeLimit = 20,
            createdAt = LocalDateTime.now()
        )
        `when`(quizSetRepository.save(any(QuizSet::class.java))).thenReturn(savedQuizSet)
        `when`(quizSetRepository.findById(quizSetId)).thenReturn(Optional.of(savedQuizSet))

        val savedQuestion = Question(
            id = questionId,
            subjectId = subjectId,
            lessonId = lessonId,
            content = "Triết học ra đời vào thời gian nào?"
        )
        `when`(questionRepository.save(any(Question::class.java))).thenReturn(savedQuestion)
        `when`(questionRepository.findAllById(listOf(questionId))).thenReturn(listOf(savedQuestion))

        val savedSetQuestion = QuizSetQuestion(
            quizSetId = quizSetId,
            questionId = questionId,
            questionOrder = 1
        )
        `when`(quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(quizSetId))
            .thenReturn(listOf(savedSetQuestion))

        val savedOptions = listOf(
            QuestionOption(id = UUID.randomUUID(), questionId = questionId, optionKey = "A", content = "Thế kỷ VIII - VI TCN", isCorrect = true),
            QuestionOption(id = UUID.randomUUID(), questionId = questionId, optionKey = "B", content = "Thế kỷ X TCN", isCorrect = false)
        )
        `when`(questionOptionRepository.findByQuestionIdIn(listOf(questionId))).thenReturn(savedOptions)

        val result = adminExamService.createExam(request)

        assertNotNull(result)
        assertEquals("Đề ôn tập Triết học Mác - Lênin", result.title)
        assertEquals(20, result.timeLimit)
        assertEquals(1, result.questions.size)
        verify(quizSetRepository).save(any(QuizSet::class.java))
        verify(questionRepository).save(any(Question::class.java))
    }

    @Test
    @DisplayName("TC-EXAM-02 - Bắt lỗi khi câu hỏi chưa chọn đáp án đúng nào")
    fun testCreateExam_MissingCorrectAnswer_ThrowsException() {
        val subjectId = UUID.randomUUID()
        `when`(subjectRepository.existsById(subjectId)).thenReturn(true)

        val request = CreateOrUpdateExamRequest(
            title = "Đề kiểm tra",
            subjectId = subjectId,
            timeLimit = 15,
            questions = listOf(
                QuestionDTO(
                    content = "Nội dung câu 1",
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "Đáp án A", isCorrect = false),
                        QuestionOptionDTO(optionKey = "B", content = "Đáp án B", isCorrect = false)
                    )
                )
            )
        )

        val ex = assertThrows<IllegalArgumentException> {
            adminExamService.createExam(request)
        }
        assertTrue(ex.message!!.contains("chưa được chọn đáp án đúng"))
    }

    @Test
    @DisplayName("TC-EXAM-03 - Bắt lỗi khi thời gian làm bài <= 0")
    fun testCreateExam_InvalidTimeLimit_ThrowsException() {
        val subjectId = UUID.randomUUID()
        `when`(subjectRepository.existsById(subjectId)).thenReturn(true)

        val request = CreateOrUpdateExamRequest(
            title = "Đề kiểm tra",
            subjectId = subjectId,
            timeLimit = 0,
            questions = listOf(
                QuestionDTO(
                    content = "Nội dung câu 1",
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "Đáp án A", isCorrect = true),
                        QuestionOptionDTO(optionKey = "B", content = "Đáp án B", isCorrect = false)
                    )
                )
            )
        )

        val ex = assertThrows<IllegalArgumentException> {
            adminExamService.createExam(request)
        }
        assertTrue(ex.message!!.contains("lớn hơn 0 phút"))
    }

    @Test
    @DisplayName("TC-EXAM-04 - getExamDetail với đề Tổng hợp (subjectId == null) trả về null và đề 0 câu không lỗi IN ()")
    fun testGetExamDetail_NullSubjectAndEmptyQuestions() {
        val examId = UUID.randomUUID()
        val quizSet = QuizSet(
            id = examId,
            subjectId = null,
            title = "Đề tổng hợp",
            totalQuestions = 0,
            timeLimit = 15,
            createdAt = LocalDateTime.now()
        )
        `when`(quizSetRepository.findById(examId)).thenReturn(Optional.of(quizSet))
        `when`(quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(examId)).thenReturn(emptyList())

        val detail = adminExamService.getExamDetail(examId)

        assertNull(detail.subjectId)
        assertEquals("Chưa phân loại", detail.subjectName)
        assertTrue(detail.questions.isEmpty())
    }
}
