package com.learningapp.api

import com.learningapp.api.dto.admin.CreateOrUpdateExamRequest
import com.learningapp.api.dto.admin.QuestionDTO
import com.learningapp.api.dto.admin.QuestionOptionDTO
import com.learningapp.api.entity.Lesson
import com.learningapp.api.entity.Subject
import com.learningapp.api.repository.*
import com.learningapp.api.service.AdminExamService
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.springframework.beans.factory.annotation.Autowired
import org.springframework.boot.test.context.SpringBootTest
import java.util.UUID

@SpringBootTest
class AdminExamDatabaseIntegrationTest {

    @Autowired
    private lateinit var adminExamService: AdminExamService

    @Autowired
    private lateinit var quizSetRepository: QuizSetRepository

    @Autowired
    private lateinit var questionRepository: QuestionRepository

    @Autowired
    private lateinit var questionOptionRepository: QuestionOptionRepository

    @Autowired
    private lateinit var quizSetQuestionRepository: QuizSetQuestionRepository

    @Autowired
    private lateinit var subjectRepository: SubjectRepository

    @Autowired
    private lateinit var lessonRepository: LessonRepository

    @Test
    @DisplayName("INTEGRATION TEST - Luồng nghiệp vụ toàn diện: Thêm, Đọc, Sửa, Xóa đề thi trong Database thực tế")
    fun testFullExamCrudWorkflowInDatabase() {
        // 1. Tạo môn học và bài học mẫu trong CSDL nếu chưa có
        val subject = subjectRepository.save(
            Subject(
                code = "TEST_EXAM_SUB_" + System.currentTimeMillis() % 10000,
                name = "Triết học Mác - Lênin (Kiểm thử)",
                displayOrder = 99
            )
        )
        val subjectId = subject.id!!

        val lesson = lessonRepository.save(
            Lesson(
                subjectId = subjectId,
                lessonNo = 1,
                title = "Bài 1: Khái luận về Triết học"
            )
        )
        val lessonId = lesson.id!!

        // 2. USE CASE: THÊM MỚI ĐỀ THI (CREATE EXAM) VÀ LƯU VÀO DATABASE
        val createRequest = CreateOrUpdateExamRequest(
            title = "Đề ôn tập Triết học Mác - Lênin",
            subjectId = subjectId,
            timeLimit = 20, // 20 phút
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
                ),
                QuestionDTO(
                    lessonId = lessonId,
                    content = "Đối tượng nghiên cứu của triết học là gì?",
                    order = 2,
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "Các quy luật chung nhất của tự nhiên, xã hội và tư duy", isCorrect = true),
                        QuestionOptionDTO(optionKey = "B", content = "Các quy luật vật lý nguyên tử", isCorrect = false),
                        QuestionOptionDTO(optionKey = "C", content = "Hiện tượng hóa học", isCorrect = false),
                        QuestionOptionDTO(optionKey = "D", content = "Các quy luật sinh học", isCorrect = false)
                    )
                )
            )
        )

        val createdExam = adminExamService.createExam(createRequest)
        val examId = createdExam.id

        // Kiểm tra Dữ liệu đã lưu chính xác vào 4 bảng trong Database:
        // Bảng 1: quiz_sets
        val savedQuizSet = quizSetRepository.findById(examId).orElse(null)
        assertNotNull(savedQuizSet)
        assertEquals("Đề ôn tập Triết học Mác - Lênin", savedQuizSet.title)
        assertEquals(2, savedQuizSet.totalQuestions)
        assertEquals(20, savedQuizSet.timeLimit)

        // Bảng 2: quiz_set_questions
        val setQuestions = quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(examId)
        assertEquals(2, setQuestions.size)
        assertEquals(1, setQuestions[0].questionOrder)
        assertEquals(2, setQuestions[1].questionOrder)

        // Bảng 3: questions
        val qIds = setQuestions.map { it.questionId }
        val questionsInDb = questionRepository.findAllById(qIds)
        assertEquals(2, questionsInDb.size)

        // Bảng 4: question_options
        val optionsInDb = questionOptionRepository.findByQuestionIdIn(qIds)
        assertEquals(8, optionsInDb.size) // 2 câu x 4 đáp án = 8 đáp án
        assertEquals(2, optionsInDb.count { it.isCorrect }) // Mỗi câu đúng 1 đáp án

        // 3. USE CASE: XEM DANH SÁCH & TÌM KIẾM (GET & SEARCH EXAMS)
        val examList = adminExamService.getExams(subjectId = subjectId, keyword = "Triết học")
        assertTrue(examList.any { it.id == examId })

        // 4. USE CASE: XEM CHI TIẾT ĐỂ SỬA (GET DETAIL FOR EDIT)
        val detail = adminExamService.getExamDetail(examId)
        assertEquals("Đề ôn tập Triết học Mác - Lênin", detail.title)
        assertEquals(2, detail.questions.size)

        // 5. USE CASE: CẬP NHẬT ĐỀ THI (UPDATE EXAM)
        val updateRequest = CreateOrUpdateExamRequest(
            title = "Đề ôn tập Triết học Mác - Lênin (Đã chỉnh sửa)",
            subjectId = subjectId,
            timeLimit = 30, // Đổi sang 30 phút
            questions = listOf(
                QuestionDTO(
                    lessonId = lessonId,
                    content = "Câu hỏi 1 đã được cập nhật nội dung?",
                    order = 1,
                    options = listOf(
                        QuestionOptionDTO(optionKey = "A", content = "Đáp án mới A", isCorrect = false),
                        QuestionOptionDTO(optionKey = "B", content = "Đáp án mới B (Đúng)", isCorrect = true),
                        QuestionOptionDTO(optionKey = "C", content = "Đáp án mới C", isCorrect = false),
                        QuestionOptionDTO(optionKey = "D", content = "Đáp án mới D", isCorrect = false)
                    )
                )
            )
        )

        val updatedExam = adminExamService.updateExam(examId, updateRequest)
        assertEquals("Đề ôn tập Triết học Mác - Lênin (Đã chỉnh sửa)", updatedExam.title)
        assertEquals(30, updatedExam.timeLimit)
        assertEquals(1, updatedExam.totalQuestions)

        // Verify trong database
        val updatedDbQuizSet = quizSetRepository.findById(examId).get()
        assertEquals(30, updatedDbQuizSet.timeLimit)
        assertEquals(1, updatedDbQuizSet.totalQuestions)

        // 6. USE CASE: XÓA ĐỀ THI (DELETE EXAM)
        val deleteResponse = adminExamService.deleteExam(examId)
        assertTrue(deleteResponse.success)

        // Verify sạch trong CSDL
        assertFalse(quizSetRepository.existsById(examId))
        assertTrue(quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(examId).isEmpty())

        // Dọn dẹp dữ liệu test môn và bài
        lessonRepository.delete(lesson)
        subjectRepository.delete(subject)
    }
}
