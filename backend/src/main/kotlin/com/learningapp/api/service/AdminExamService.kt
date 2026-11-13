package com.learningapp.api.service

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.admin.*
import com.learningapp.api.entity.Question
import com.learningapp.api.entity.QuestionOption
import com.learningapp.api.entity.QuizSet
import com.learningapp.api.entity.QuizSetQuestion
import com.learningapp.api.repository.*
import org.springframework.stereotype.Service
import org.springframework.transaction.annotation.Transactional
import java.time.format.DateTimeFormatter
import java.util.UUID

@Service
class AdminExamService(
    private val quizSetRepository: QuizSetRepository,
    private val questionRepository: QuestionRepository,
    private val questionOptionRepository: QuestionOptionRepository,
    private val quizSetQuestionRepository: QuizSetQuestionRepository,
    private val subjectRepository: SubjectRepository,
    private val lessonRepository: LessonRepository
) {
    private val displayDateFormatter = DateTimeFormatter.ofPattern("d/M/yyyy")

    /**
     * Lấy danh sách đề thi kèm tìm kiếm từ khóa và lọc môn học (Màn 16)
     */
    fun getExams(subjectId: UUID?, keyword: String?): List<AdminExamListResponse> {
        val trimmedKeyword = keyword?.trim()
        val quizSets = quizSetRepository.searchQuizSets(subjectId, trimmedKeyword)

        // Cache danh sách môn học để map tên môn nhanh chóng
        val subjectMap = subjectRepository.findAll().associateBy { it.id }

        return quizSets.map { qs ->
            val subjectName = qs.subjectId?.let { subjectMap[it]?.name } ?: "Chưa phân loại"
            AdminExamListResponse(
                id = qs.id ?: UUID.randomUUID(),
                title = qs.title,
                subjectId = qs.subjectId,
                subjectName = subjectName,
                totalQuestions = qs.totalQuestions,
                timeLimit = qs.timeLimit,
                createdAt = qs.createdAt.format(displayDateFormatter)
            )
        }
    }

    /**
     * Lấy chi tiết đề thi gồm toàn bộ câu hỏi và đáp án A, B, C, D (Màn 18 khi Sửa)
     */
    fun getExamDetail(id: UUID): AdminExamDetailResponse {
        val quizSet = quizSetRepository.findById(id).orElseThrow {
            IllegalArgumentException("Không tìm thấy đề thi với ID: $id")
        }

        val subject = quizSet.subjectId?.let { subjectRepository.findById(it).orElse(null) }
        val subjectName = subject?.name ?: "Chưa phân loại"

        val setQuestions = quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(id)
        val questionIds = setQuestions.map { it.questionId }

        val questionsMap = questionRepository.findAllById(questionIds).associateBy { it.id }
        val options = questionOptionRepository.findByQuestionIdIn(questionIds)
        val optionsByQuestionId = options.groupBy { it.questionId }

        // Lấy tiêu đề bài học chỉ cho các câu hỏi trong đề này
        val lessonIds = questionsMap.values.mapNotNull { it?.lessonId }
        val lessonMap = if (lessonIds.isNotEmpty()) lessonRepository.findAllById(lessonIds).associateBy { it.id } else emptyMap()

        val questionDTOs = setQuestions.map { sq ->
            val q = questionsMap[sq.questionId]
            val qOptions = optionsByQuestionId[sq.questionId]?.sortedBy { it.optionKey } ?: emptyList()

            QuestionDTO(
                id = q?.id,
                lessonId = q?.lessonId,
                lessonTitle = q?.lessonId?.let { lessonMap[it]?.title },
                content = q?.content ?: "",
                order = sq.questionOrder,
                options = qOptions.map { opt ->
                    QuestionOptionDTO(
                        id = opt.id,
                        optionKey = opt.optionKey,
                        content = opt.content,
                        isCorrect = opt.isCorrect
                    )
                }
            )
        }

        return AdminExamDetailResponse(
            id = quizSet.id ?: id,
            title = quizSet.title,
            subjectId = quizSet.subjectId ?: UUID.randomUUID(),
            subjectName = subjectName,
            timeLimit = quizSet.timeLimit,
            totalQuestions = quizSet.totalQuestions,
            createdAt = quizSet.createdAt.format(displayDateFormatter),
            questions = questionDTOs
        )
    }

    /**
     * Thêm mới đề thi và danh sách câu hỏi kèm đáp án (Màn 18)
     */
    @Transactional
    fun createExam(request: CreateOrUpdateExamRequest): AdminExamDetailResponse {
        validateExamRequest(request)

        val newQuizSet = QuizSet(
            subjectId = request.subjectId,
            title = request.title.trim(),
            totalQuestions = request.questions.size,
            timeLimit = request.timeLimit
        )
        val savedQuizSet = quizSetRepository.save(newQuizSet)
        val quizSetId = savedQuizSet.id ?: throw IllegalStateException("Lưu đề thi thất bại!")

        saveQuestionsAndOptions(quizSetId, request.subjectId, request.questions)

        return getExamDetail(quizSetId)
    }

    /**
     * Cập nhật thông tin đề thi và câu hỏi (Màn 18)
     */
    @Transactional
    fun updateExam(id: UUID, request: CreateOrUpdateExamRequest): AdminExamDetailResponse {
        validateExamRequest(request)

        val existingQuizSet = quizSetRepository.findById(id).orElseThrow {
            IllegalArgumentException("Không tìm thấy đề thi cần sửa với ID: $id")
        }

        existingQuizSet.title = request.title.trim()
        existingQuizSet.subjectId = request.subjectId
        existingQuizSet.timeLimit = request.timeLimit
        existingQuizSet.totalQuestions = request.questions.size
        quizSetRepository.save(existingQuizSet)

        // Lấy danh sách câu hỏi cũ của đề này để xóa liên kết và dọn dẹp
        val oldSetQuestions = quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(id)
        val oldQuestionIds = oldSetQuestions.map { it.questionId }

        // Xóa liên kết quiz_set_questions cũ
        quizSetQuestionRepository.deleteByQuizSetId(id)

        // Xóa options và questions cũ của đề này
        if (oldQuestionIds.isNotEmpty()) {
            questionOptionRepository.deleteByQuestionIdIn(oldQuestionIds)
            questionRepository.deleteAllById(oldQuestionIds)
        }

        // Lưu danh sách câu hỏi và options mới
        saveQuestionsAndOptions(id, request.subjectId, request.questions)

        return getExamDetail(id)
    }

    /**
     * Xóa 1 đề thi (tối giản bằng cách ủy quyền sang bulkDeleteExams)
     */
    @Transactional
    fun deleteExam(id: UUID): ApiResponse = bulkDeleteExams(listOf(id))

    /**
     * Xóa nhiều đề thi cùng lúc (Bulk Delete)
     */
    @Transactional
    fun bulkDeleteExams(ids: List<UUID>): ApiResponse {
        if (ids.isEmpty()) {
            throw IllegalArgumentException("Vui lòng chọn ít nhất 1 đề thi để xóa!")
        }

        val setQuestions = quizSetQuestionRepository.findByQuizSetIdIn(ids)
        val questionIds = setQuestions.map { it.questionId }

        quizSetQuestionRepository.deleteByQuizSetIdIn(ids)

        if (questionIds.isNotEmpty()) {
            questionOptionRepository.deleteByQuestionIdIn(questionIds)
            questionRepository.deleteAllById(questionIds)
        }

        quizSetRepository.deleteAllById(ids)
        val message = if (ids.size == 1) "Đã xóa đề thi thành công!" else "Đã xóa ${ids.size} đề thi thành công!"
        return ApiResponse(success = true, message = message)
    }

    /**
     * Helper: Lưu danh sách câu hỏi, options và tạo liên kết trong quiz_set_questions
     */
    private fun saveQuestionsAndOptions(quizSetId: UUID, subjectId: UUID, questions: List<QuestionDTO>) {
        questions.forEachIndexed { index, qDto ->
            val questionOrder = index + 1

            // 1. Lưu câu hỏi vào bảng questions
            val questionEntity = Question(
                subjectId = subjectId,
                lessonId = qDto.lessonId,
                content = qDto.content.trim()
            )
            val savedQuestion = questionRepository.save(questionEntity)
            val questionId = savedQuestion.id ?: throw IllegalStateException("Lưu câu hỏi thất bại!")

            // 2. Lưu liên kết vào quiz_set_questions
            val setQuestion = QuizSetQuestion(
                quizSetId = quizSetId,
                questionId = questionId,
                questionOrder = questionOrder
            )
            quizSetQuestionRepository.save(setQuestion)

            // 3. Lưu các đáp án A, B, C, D vào question_options
            val optionEntities = qDto.options.map { opt ->
                QuestionOption(
                    questionId = questionId,
                    optionKey = opt.optionKey.trim().uppercase(),
                    content = opt.content.trim(),
                    isCorrect = opt.isCorrect
                )
            }
            questionOptionRepository.saveAll(optionEntities)
        }
    }

    /**
     * Kiểm tra tính hợp lệ của dữ liệu đầu vào (Validation)
     */
    private fun validateExamRequest(request: CreateOrUpdateExamRequest) {
        if (request.title.trim().isBlank()) {
            throw IllegalArgumentException("Tên đề thi không được để trống!")
        }
        if (request.title.trim().length > 255) {
            throw IllegalArgumentException("Tên đề thi không được vượt quá 255 ký tự!")
        }
        if (!subjectRepository.existsById(request.subjectId)) {
            throw IllegalArgumentException("Môn học được chọn không tồn tại trong hệ thống!")
        }
        if (request.timeLimit <= 0) {
            throw IllegalArgumentException("Thời gian làm bài phải lớn hơn 0 phút!")
        }
        if (request.questions.isEmpty()) {
            throw IllegalArgumentException("Đề thi phải có ít nhất một câu hỏi!")
        }

        request.questions.forEachIndexed { index, q ->
            val orderNum = index + 1
            if (q.content.trim().isBlank()) {
                throw IllegalArgumentException("Nội dung Câu $orderNum không được để trống!")
            }
            if (q.lessonId != null && !lessonRepository.existsById(q.lessonId)) {
                throw IllegalArgumentException("Bài học được chọn ở Câu $orderNum không tồn tại!")
            }
            if (q.options.size < 2) {
                throw IllegalArgumentException("Câu $orderNum phải có ít nhất 2 đáp án lựa chọn!")
            }

            val blankOption = q.options.firstOrNull { it.content.trim().isBlank() }
            if (blankOption != null) {
                throw IllegalArgumentException("Phương án ${blankOption.optionKey} của Câu $orderNum không được để trống nội dung!")
            }

            val correctCount = q.options.count { it.isCorrect }
            if (correctCount == 0) {
                throw IllegalArgumentException("Câu $orderNum chưa được chọn đáp án đúng! Vui lòng tích chọn một đáp án đúng.")
            }
            if (correctCount > 1) {
                throw IllegalArgumentException("Câu $orderNum chỉ được phép có đúng 1 đáp án chính xác!")
            }
        }
    }
}
