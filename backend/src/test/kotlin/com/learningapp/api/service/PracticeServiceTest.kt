package com.learningapp.api.service

import com.learningapp.api.dto.practice.SubmitAnswerItem
import com.learningapp.api.dto.practice.SubmitQuizRequest
import com.learningapp.api.entity.*
import com.learningapp.api.repository.*
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.extension.ExtendWith
import org.mockito.ArgumentMatchers.any
import org.mockito.InjectMocks
import org.mockito.Mock
import org.mockito.Mockito.`when`
import org.mockito.junit.jupiter.MockitoExtension
import org.springframework.data.domain.Sort
import java.math.BigDecimal
import java.util.*

@ExtendWith(MockitoExtension::class)
class PracticeServiceTest {

    @Mock
    private lateinit var quizSetRepository: QuizSetRepository

    @Mock
    private lateinit var questionRepository: QuestionRepository

    @Mock
    private lateinit var questionOptionRepository: QuestionOptionRepository

    @Mock
    private lateinit var quizSetQuestionRepository: QuizSetQuestionRepository

    @Mock
    private lateinit var quizAttemptRepository: QuizAttemptRepository

    @Mock
    private lateinit var quizAnswerRepository: QuizAnswerRepository

    @Mock
    private lateinit var subjectRepository: SubjectRepository

    @Mock
    private lateinit var lessonRepository: LessonRepository

    @InjectMocks
    private lateinit var practiceService: PracticeService

    @Test
    @DisplayName("TC-PRACTICE-01: Lấy Dashboard thành công - trả về đề mới nhất và điểm cao nhất")
    fun testGetDashboard_Success() {
        val userId = UUID.randomUUID()
        val subjectId = UUID.randomUUID()
        val quiz1Id = UUID.randomUUID()
        val quiz2Id = UUID.randomUUID()

        val subject = Subject(id = subjectId, code = "KTCT", name = "Kinh tế chính trị", displayOrder = 1)
        val quiz1 = QuizSet(id = quiz1Id, subjectId = subjectId, title = "Giá trị thặng dư", totalQuestions = 10, timeLimit = 12)
        val quiz2 = QuizSet(id = quiz2Id, subjectId = subjectId, title = "Hàng hóa tiền tệ", totalQuestions = 8, timeLimit = 10)

        `when`(quizSetRepository.findAll(any(Sort::class.java))).thenReturn(listOf(quiz1, quiz2))
        `when`(subjectRepository.findAll()).thenReturn(listOf(subject))
        `when`(quizAttemptRepository.findHighestScoresByUser(userId)).thenReturn(
            listOf(arrayOf<Any>(quiz1Id, BigDecimal(70)))
        )
        `when`(quizAttemptRepository.findCompletedQuizSetIdsByUser(userId)).thenReturn(listOf(quiz1Id))

        val response = practiceService.getDashboard(userId, "ALL")

        assertNotNull(response.featuredExam)
        assertEquals("Giá trị thặng dư", response.featuredExam?.title)
        assertEquals(2, response.exams.size)

        val item1 = response.exams.first { it.id == quiz1Id }
        assertTrue(item1.isCompleted)
        assertEquals(70, item1.highestScore)
        assertEquals("70 điểm cao nhất", item1.statusText)

        val item2 = response.exams.first { it.id == quiz2Id }
        assertFalse(item2.isCompleted)
        assertNull(item2.highestScore)
        assertEquals("chưa làm", item2.statusText)
    }

    @Test
    @DisplayName("TC-PRACTICE-02: Lọc danh sách đề thi theo 'COMPLETED' (Đã làm)")
    fun testGetDashboard_FilterCompleted() {
        val userId = UUID.randomUUID()
        val quiz1Id = UUID.randomUUID()
        val quiz2Id = UUID.randomUUID()

        val quiz1 = QuizSet(id = quiz1Id, title = "Đề 1", totalQuestions = 10, timeLimit = 15)
        val quiz2 = QuizSet(id = quiz2Id, title = "Đề 2", totalQuestions = 10, timeLimit = 15)

        `when`(quizSetRepository.findAll(any(Sort::class.java))).thenReturn(listOf(quiz1, quiz2))
        `when`(subjectRepository.findAll()).thenReturn(emptyList())
        `when`(quizAttemptRepository.findHighestScoresByUser(userId)).thenReturn(
            listOf(arrayOf<Any>(quiz1Id, BigDecimal(90)))
        )
        `when`(quizAttemptRepository.findCompletedQuizSetIdsByUser(userId)).thenReturn(listOf(quiz1Id))

        val response = practiceService.getDashboard(userId, "COMPLETED")

        assertEquals(1, response.exams.size)
        assertEquals(quiz1Id, response.exams.first().id)
        assertTrue(response.exams.first().isCompleted)
    }

    @Test
    @DisplayName("TC-PRACTICE-03: Lấy bộ câu hỏi để làm bài (/play ẩn đáp án đúng & lời giải)")
    fun testGetQuizPlay_Success() {
        val quizId = UUID.randomUUID()
        val q1Id = UUID.randomUUID()
        val opt1Id = UUID.randomUUID()
        val opt2Id = UUID.randomUUID()

        val quizSet = QuizSet(id = quizId, title = "Đề test", totalQuestions = 1, timeLimit = 10)
        val sq = QuizSetQuestion(quizSetId = quizId, questionId = q1Id, questionOrder = 1)
        val question = Question(
            id = q1Id,
            subjectId = UUID.randomUUID(),
            content = "Câu hỏi 1",
            explanation = "Giải thích mật"
        )
        val opt1 = QuestionOption(id = opt1Id, questionId = q1Id, optionKey = "A", content = "Đáp án A", isCorrect = true)
        val opt2 = QuestionOption(id = opt2Id, questionId = q1Id, optionKey = "B", content = "Đáp án B", isCorrect = false)

        `when`(quizSetRepository.findById(quizId)).thenReturn(Optional.of(quizSet))
        `when`(quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(quizId)).thenReturn(listOf(sq))
        `when`(questionRepository.findAllById(listOf(q1Id))).thenReturn(listOf(question))
        `when`(questionOptionRepository.findByQuestionIdIn(listOf(q1Id))).thenReturn(listOf(opt1, opt2))

        val response = practiceService.getQuizPlay(quizId)

        assertEquals("Đề test", response.title)
        assertEquals(1, response.questions.size)
        val q = response.questions.first()
        assertEquals("Câu hỏi 1", q.content)
        assertNull(q.explanation)
        assertEquals(2, q.options.size)
        assertFalse(q.options.first { it.optionKey == "A" }.isCorrect)
        assertFalse(q.options.first { it.optionKey == "B" }.isCorrect)
    }

    @Test
    @DisplayName("TC-PRACTICE-04: Nộp bài làm trắc nghiệm, tính điểm chính xác và lưu kết quả (Screen 21)")
    fun testSubmitQuiz_Success() {
        val userId = UUID.randomUUID()
        val quizId = UUID.randomUUID()
        val q1Id = UUID.randomUUID()
        val q2Id = UUID.randomUUID()
        val optCorrect1 = UUID.randomUUID()
        val optWrong1 = UUID.randomUUID()
        val optCorrect2 = UUID.randomUUID()

        val quizSet = QuizSet(id = quizId, title = "Đề tổng hợp giữa kỳ", totalQuestions = 2, timeLimit = 20)
        val sqList = listOf(
            QuizSetQuestion(quizSetId = quizId, questionId = q1Id, questionOrder = 1),
            QuizSetQuestion(quizSetId = quizId, questionId = q2Id, questionOrder = 2)
        )
        val options = listOf(
            QuestionOption(id = optCorrect1, questionId = q1Id, optionKey = "A", content = "A", isCorrect = true),
            QuestionOption(id = optWrong1, questionId = q1Id, optionKey = "B", content = "B", isCorrect = false),
            QuestionOption(id = optCorrect2, questionId = q2Id, optionKey = "C", content = "C", isCorrect = true)
        )

        `when`(quizSetRepository.findById(quizId)).thenReturn(Optional.of(quizSet))
        `when`(quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(quizId)).thenReturn(sqList)
        `when`(questionOptionRepository.findByQuestionIdIn(listOf(q1Id, q2Id))).thenReturn(options)

        val mockSavedAttempt = QuizAttempt(
            id = UUID.randomUUID(),
            userId = userId,
            quizSetId = quizId,
            score = BigDecimal(50),
            correctCount = 1,
            totalQuestions = 2
        )
        `when`(quizAttemptRepository.save(any(QuizAttempt::class.java))).thenReturn(mockSavedAttempt)

        val request = SubmitQuizRequest(
            quizSetId = quizId,
            timeSpentSeconds = 120,
            answers = listOf(
                SubmitAnswerItem(questionId = q1Id, selectedOptionId = optCorrect1), // Đúng
                SubmitAnswerItem(questionId = q2Id, selectedOptionId = optWrong1)    // Sai
            )
        )

        val result = practiceService.submitQuiz(userId, request)

        assertEquals(50, result.score)
        assertEquals(1, result.correctCount)
        assertEquals(2, result.totalQuestions)
        assertEquals(120, result.timeSpentSeconds)
        assertEquals("Đề tổng hợp giữa kỳ", result.quizTitle)
        assertEquals("Đúng 1/2 câu · Đề tổng hợp giữa kỳ", result.summaryText)
        assertEquals(optCorrect1, result.userAnswers[q1Id])
        assertEquals(optWrong1, result.userAnswers[q2Id])
        assertEquals(2, result.questions.size)
        assertTrue(result.questions.first { it.id == q1Id }.options.first { it.id == optCorrect1 }.isCorrect)
    }

    @Test
    @DisplayName("TC-PRACTICE-05: Lấy lịch sử các lần làm bài của 1 đề thi")
    fun testGetExamAttempts_Success() {
        val userId = UUID.randomUUID()
        val quizId = UUID.randomUUID()
        val att1 = QuizAttempt(
            id = UUID.randomUUID(),
            userId = userId,
            quizSetId = quizId,
            score = BigDecimal(90),
            correctCount = 9,
            totalQuestions = 10,
            timeSpentSeconds = 180
        )

        `when`(quizSetRepository.existsById(quizId)).thenReturn(true)
        `when`(quizAttemptRepository.findByUserIdAndQuizSetIdOrderBySubmittedAtDesc(userId, quizId))
            .thenReturn(listOf(att1))

        val list = practiceService.getExamAttempts(quizId, userId)
        assertEquals(1, list.size)
        assertEquals(90, list.first().score)
        assertEquals(180, list.first().timeSpentSeconds)
    }

    @Test
    @DisplayName("TC-PRACTICE-06: Xem lại lời giải của lần làm bài cũ và chặn xem chéo tài khoản")
    fun testGetAttemptReview_SuccessAndAuthCheck() {
        val userId = UUID.randomUUID()
        val otherUserId = UUID.randomUUID()
        val attemptId = UUID.randomUUID()
        val quizId = UUID.randomUUID()
        val q1Id = UUID.randomUUID()
        val opt1Id = UUID.randomUUID()

        val attempt = QuizAttempt(
            id = attemptId,
            userId = userId,
            quizSetId = quizId,
            score = BigDecimal(100),
            correctCount = 1,
            totalQuestions = 1,
            timeSpentSeconds = 45
        )
        val quizSet = QuizSet(id = quizId, title = "Đề ôn tập", totalQuestions = 1, timeLimit = 10)
        val sq = QuizSetQuestion(quizSetId = quizId, questionId = q1Id, questionOrder = 1)
        val question = Question(id = q1Id, subjectId = UUID.randomUUID(), content = "Câu 1", explanation = "Vì A đúng")
        val opt1 = QuestionOption(id = opt1Id, questionId = q1Id, optionKey = "A", content = "A", isCorrect = true)
        val answer = QuizAnswer(attemptId = attemptId, questionId = q1Id, selectedOptionId = opt1Id, isCorrect = true)

        `when`(quizAttemptRepository.findById(attemptId)).thenReturn(Optional.of(attempt))
        `when`(quizSetRepository.findById(quizId)).thenReturn(Optional.of(quizSet))
        `when`(quizAnswerRepository.findByAttemptId(attemptId)).thenReturn(listOf(answer))
        `when`(quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(quizId)).thenReturn(listOf(sq))
        `when`(questionRepository.findAllById(listOf(q1Id))).thenReturn(listOf(question))
        `when`(questionOptionRepository.findByQuestionIdIn(listOf(q1Id))).thenReturn(listOf(opt1))

        val review = practiceService.getAttemptReview(attemptId, userId)
        assertEquals(100, review.score)
        assertEquals(45, review.timeSpentSeconds)
        assertEquals("Vì A đúng", review.questions.first().explanation)
        assertTrue(review.questions.first().options.first().isCorrect)
        assertEquals(opt1Id, review.userAnswers[q1Id])

        assertThrows(IllegalArgumentException::class.java) {
            practiceService.getAttemptReview(attemptId, otherUserId)
        }
    }
}
