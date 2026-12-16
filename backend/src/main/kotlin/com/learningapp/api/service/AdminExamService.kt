package com.learningapp.api.service

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.admin.*
import com.learningapp.api.entity.Question
import com.learningapp.api.entity.QuestionOption
import com.learningapp.api.entity.QuizSet
import com.learningapp.api.entity.QuizSetQuestion
import com.learningapp.api.repository.*
import com.learningapp.api.util.SecurityContextHelper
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
    private val lessonRepository: LessonRepository,
    private val quizAnswerRepository: QuizAnswerRepository,
    private val quizAttemptRepository: QuizAttemptRepository,
    private val systemLogService: SystemLogService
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

        val questionsMap = if (questionIds.isNotEmpty()) {
            questionRepository.findAllById(questionIds).associateBy { it.id }
        } else emptyMap()
        val options = if (questionIds.isNotEmpty()) {
            questionOptionRepository.findByQuestionIdIn(questionIds)
        } else emptyList()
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
                explanation = q?.explanation,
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
            subjectId = quizSet.subjectId,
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

        val actorId = SecurityContextHelper.getCurrentUserId()
        val newQuizSet = QuizSet(
            subjectId = request.subjectId,
            title = request.title.trim(),
            totalQuestions = request.questions.size,
            timeLimit = request.timeLimit,
            createdBy = actorId,
            updatedBy = actorId
        )
        val savedQuizSet = quizSetRepository.save(newQuizSet)
        val quizSetId = savedQuizSet.id ?: throw IllegalStateException("Lưu đề thi thất bại!")

        saveQuestionsAndOptions(quizSetId, request.subjectId, request.questions)

        systemLogService?.recordLog(
            module = "EXAM",
            action = "CREATE",
            description = "Tạo đề thi mới \"${savedQuizSet.title}\" (${request.questions.size} câu hỏi)",
            targetType = "QUIZ_SET",
            targetId = quizSetId,
            targetLabel = savedQuizSet.title
        )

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
        existingQuizSet.updatedBy = SecurityContextHelper.getCurrentUserId()
        quizSetRepository.saveAndFlush(existingQuizSet)

        // Lấy danh sách câu hỏi cũ của đề này để quản lý dọn dẹp
        val oldSetQuestions = quizSetQuestionRepository.findByQuizSetIdOrderByQuestionOrderAsc(id)
        val oldQuestionIds = oldSetQuestions.map { it.questionId }.toSet()

        // 1. Nếu admin sửa hoặc xóa câu hỏi cũ: Xóa sạch lịch sử làm bài và điểm số của đề thi này
        if (hasExistingQuestionsChanged(oldQuestionIds, request.questions)) {
            val attempts = quizAttemptRepository.findByQuizSetIdIn(listOf(id))
            val attemptIds = attempts.mapNotNull { it.id }
            if (attemptIds.isNotEmpty()) {
                quizAnswerRepository.deleteByAttemptIdIn(attemptIds)
                quizAttemptRepository.deleteByQuizSetIdIn(listOf(id))
            }
        }

        // 2. Xóa toàn bộ liên kết quiz_set_questions cũ của đề này qua JPQL @Modifying trực tiếp
        quizSetQuestionRepository.deleteByQuizSetId(id)

        // 2. Cập nhật câu hỏi cũ hoặc tạo mới câu hỏi theo danh sách từ form
        val currentQuestionIds = mutableSetOf<UUID>()
        val newSetQuestions = mutableListOf<QuizSetQuestion>()

        request.questions.forEachIndexed { index, qDto ->
            val questionOrder = index + 1
            val questionId: UUID

            val existingQuestion = if (qDto.id != null) {
                questionRepository.findById(qDto.id).orElse(null)
            } else null

            if (existingQuestion != null) {
                // Cập nhật câu hỏi đã có (giữ nguyên ID để không phá vỡ liên kết bài làm của học sinh)
                existingQuestion.subjectId = request.subjectId
                existingQuestion.lessonId = qDto.lessonId
                existingQuestion.content = qDto.content.trim()
                existingQuestion.explanation = qDto.explanation?.trim()
                existingQuestion.updatedBy = SecurityContextHelper.getCurrentUserId()
                val savedQ = questionRepository.saveAndFlush(existingQuestion)
                questionId = savedQ.id!!

                // Cập nhật các đáp án của câu hỏi này (xóa đáp án bị gỡ khỏi form)
                val existingOptionsList = questionOptionRepository.findByQuestionIdOrderByOptionKeyAsc(questionId)
                val incomingKeys = qDto.options.map { it.optionKey.trim().uppercase() }.toSet()
                val optionsToDelete = existingOptionsList.filter { it.optionKey.uppercase() !in incomingKeys }
                if (optionsToDelete.isNotEmpty()) {
                    questionOptionRepository.deleteAll(optionsToDelete)
                    questionOptionRepository.flush()
                }
                val existingOptions = existingOptionsList
                    .filter { it.optionKey.uppercase() in incomingKeys }
                    .associateBy { it.optionKey.uppercase() }

                val optionsToSave = mutableListOf<QuestionOption>()
                for (optDto in qDto.options) {
                    val key = optDto.optionKey.trim().uppercase()
                    val existingOpt = existingOptions[key]
                    if (existingOpt != null) {
                        existingOpt.content = optDto.content.trim()
                        existingOpt.isCorrect = optDto.isCorrect
                        optionsToSave.add(existingOpt)
                    } else {
                        optionsToSave.add(
                            QuestionOption(
                                questionId = questionId,
                                optionKey = key,
                                content = optDto.content.trim(),
                                isCorrect = optDto.isCorrect
                            )
                        )
                    }
                }
                questionOptionRepository.saveAllAndFlush(optionsToSave)
            } else {
                // Tạo mới câu hỏi
                val actorId = SecurityContextHelper.getCurrentUserId()
                val newQuestion = Question(
                    subjectId = request.subjectId,
                    lessonId = qDto.lessonId,
                    content = qDto.content.trim(),
                    explanation = qDto.explanation?.trim(),
                    createdBy = actorId,
                    updatedBy = actorId
                )
                val savedQuestion = questionRepository.saveAndFlush(newQuestion)
                questionId = savedQuestion.id ?: throw IllegalStateException("Lưu câu hỏi thất bại!")

                val optionEntities = qDto.options.map { opt ->
                    QuestionOption(
                        questionId = questionId,
                        optionKey = opt.optionKey.trim().uppercase(),
                        content = opt.content.trim(),
                        isCorrect = opt.isCorrect
                    )
                }
                questionOptionRepository.saveAllAndFlush(optionEntities)
            }

            currentQuestionIds.add(questionId)
            newSetQuestions.add(
                QuizSetQuestion(
                    quizSetId = id,
                    questionId = questionId,
                    questionOrder = questionOrder
                )
            )
        }

        // Lưu tất cả liên kết quiz_set_questions mới
        quizSetQuestionRepository.saveAllAndFlush(newSetQuestions)

        // 3. Dọn dẹp câu hỏi bị admin xóa khỏi đề thi nếu không còn thuộc đề nào khác
        val removedQuestionIds = oldQuestionIds - currentQuestionIds
        for (qId in removedQuestionIds) {
            val isUsedInOtherExam = quizSetQuestionRepository.existsByQuestionId(qId)
            if (!isUsedInOtherExam) {
                quizAnswerRepository.deleteByQuestionId(qId)
                questionOptionRepository.deleteByQuestionId(qId)
                questionRepository.deleteById(qId)
            }
        }

        systemLogService?.recordLog(
            module = "EXAM",
            action = "UPDATE",
            description = "Cập nhật đề thi \"${existingQuizSet.title}\" (${request.questions.size} câu hỏi)",
            targetType = "QUIZ_SET",
            targetId = id,
            targetLabel = existingQuizSet.title
        )

        return getExamDetail(id)
    }

    /**
     * Xóa 1 đề thi (tối giản bằng cách ủy quyền sang bulkDeleteExams)
     */
    @Transactional
    fun deleteExam(id: UUID): ApiResponse = bulkDeleteExams(listOf(id))

    /**
     * Xóa nhiều đề thi cùng lúc (Bulk Delete)
     * Áp dụng Cascade Delete: Xóa sạch toàn bộ lượt thi, câu trả lời của học sinh liên quan đến đề thi này
     */
    @Transactional
    fun bulkDeleteExams(ids: List<UUID>): ApiResponse {
        if (ids.isEmpty()) {
            throw IllegalArgumentException("Vui lòng chọn ít nhất 1 đề thi để xóa!")
        }

        // 1. Lấy danh sách câu hỏi thuộc các đề thi cần xóa
        val setQuestions = quizSetQuestionRepository.findByQuizSetIdIn(ids)
        val questionIds = setQuestions.map { it.questionId }.toSet()

        // 2. Cascade Delete: Xóa toàn bộ kết quả thi của học sinh đối với các đề thi này
        val attempts = quizAttemptRepository.findByQuizSetIdIn(ids)
        val attemptIds = attempts.mapNotNull { it.id }
        if (attemptIds.isNotEmpty()) {
            quizAnswerRepository.deleteByAttemptIdIn(attemptIds)
            quizAttemptRepository.deleteByQuizSetIdIn(ids)
        }

        // 3. Xóa liên kết đề thi - câu hỏi trong quiz_set_questions
        quizSetQuestionRepository.deleteByQuizSetIdIn(ids)

        // 4. Xóa đề thi trong quiz_sets
        val examSnapshots = quizSetRepository.findAllById(ids)
        val examLabels = examSnapshots.joinToString(", ") { it.title }.ifEmpty { "${ids.size} đề thi" }.take(255)
        quizSetRepository.deleteAllById(ids)
        quizSetRepository.flush()

        // 5. Dọn dẹp câu hỏi và options nếu câu hỏi không còn nằm trong đề thi nào khác
        for (qId in questionIds) {
            val isUsedInOtherExam = quizSetQuestionRepository.existsByQuestionId(qId)
            if (!isUsedInOtherExam) {
                quizAnswerRepository.deleteByQuestionId(qId)
                questionOptionRepository.deleteByQuestionId(qId)
                questionRepository.deleteById(qId)
            }
        }

        systemLogService?.recordLog(
            module = "EXAM",
            action = if (ids.size == 1) "DELETE" else "BULK_DELETE",
            description = "Xóa ${ids.size} đề thi: $examLabels",
            targetType = "QUIZ_SET",
            targetId = if (ids.size == 1) ids.first() else null,
            targetLabel = examLabels,
            metadata = """{"count":${ids.size}}"""
        )

        val message = if (ids.size == 1) "Đã xóa đề thi thành công!" else "Đã xóa ${ids.size} đề thi thành công!"
        return ApiResponse(success = true, message = message)
    }

    /**
     * Helper: Lưu danh sách câu hỏi, options và tạo liên kết trong quiz_set_questions
     */
    private fun saveQuestionsAndOptions(quizSetId: UUID, subjectId: UUID, questions: List<QuestionDTO>) {
        val setQuestions = mutableListOf<QuizSetQuestion>()
        val actorId = SecurityContextHelper.getCurrentUserId()
        questions.forEachIndexed { index, qDto ->
            val questionOrder = index + 1

            // 1. Lưu câu hỏi vào bảng questions
            val questionEntity = Question(
                subjectId = subjectId,
                lessonId = qDto.lessonId,
                content = qDto.content.trim(),
                explanation = qDto.explanation?.trim(),
                createdBy = actorId,
                updatedBy = actorId
            )
            val savedQuestion = questionRepository.save(questionEntity)
            val questionId = savedQuestion.id ?: throw IllegalStateException("Lưu câu hỏi thất bại!")

            // 2. Lưu liên kết vào quiz_set_questions
            setQuestions.add(
                QuizSetQuestion(
                    quizSetId = quizSetId,
                    questionId = questionId,
                    questionOrder = questionOrder
                )
            )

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
        quizSetQuestionRepository.saveAll(setQuestions)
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

    /**
     * Ponytail Refactor: Kiểm tra xem các câu hỏi cũ trong đề thi có bị thay đổi nội dung, đáp án, hoặc bị xóa bớt hay không
     */
    private fun hasExistingQuestionsChanged(
        oldQuestionIds: Set<UUID>,
        requestQuestions: List<QuestionDTO>
    ): Boolean {
        val requestQuestionIds = requestQuestions.mapNotNull { it.id }.toSet()
        if (oldQuestionIds.any { it !in requestQuestionIds }) {
            return true // Có câu hỏi cũ bị xóa khỏi đề
        }

        if (oldQuestionIds.isEmpty()) return false

        val oldQuestionsMap = questionRepository.findAllById(oldQuestionIds).associateBy { it.id }
        val oldOptionsMap = questionOptionRepository.findByQuestionIdIn(oldQuestionIds.toList()).groupBy { it.questionId }

        for (qDto in requestQuestions) {
            val qId = qDto.id ?: continue
            if (!oldQuestionIds.contains(qId)) continue

            val oldQ = oldQuestionsMap[qId] ?: return true
            if (oldQ.content.trim() != qDto.content.trim() ||
                (oldQ.explanation?.trim() ?: "") != (qDto.explanation?.trim() ?: "") ||
                oldQ.lessonId != qDto.lessonId
            ) {
                return true
            }

            val oldOpts = oldOptionsMap[qId]?.associateBy { it.optionKey.uppercase() } ?: emptyMap()
            if (oldOpts.size != qDto.options.size) return true

            for (optDto in qDto.options) {
                val key = optDto.optionKey.trim().uppercase()
                val oldOpt = oldOpts[key] ?: return true
                if (oldOpt.content.trim() != optDto.content.trim() || oldOpt.isCorrect != optDto.isCorrect) {
                    return true
                }
            }
        }
        return false
    }
}
