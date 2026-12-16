package com.learningapp.api.service

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.admin.AdminLessonResponse
import com.learningapp.api.entity.Document
import com.learningapp.api.entity.Lesson
import com.learningapp.api.repository.DocumentRepository
import com.learningapp.api.repository.LessonRepository
import com.learningapp.api.repository.SubjectRepository
import com.learningapp.api.util.FileStorageHelper
import com.learningapp.api.util.SecurityContextHelper
import org.apache.pdfbox.Loader
import org.apache.pdfbox.pdmodel.PDDocument
import org.springframework.stereotype.Service
import org.springframework.transaction.annotation.Transactional
import org.springframework.web.multipart.MultipartFile
import java.io.File
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter
import java.util.UUID

@Service
class AdminLessonService(
    private val lessonRepository: LessonRepository,
    private val subjectRepository: SubjectRepository,
    private val documentRepository: DocumentRepository,
    private val systemLogService: SystemLogService
) {
    private val dateFormatter = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")

    /**
     * Tự động trích xuất tổng số trang (total_pages) của file PDF bằng Apache PDFBox
     */
    private fun extractPdfTotalPages(file: File): Int? {
        return try {
            val doc: PDDocument = Loader.loadPDF(file)
            doc.use { it.numberOfPages }
        } catch (e: Exception) {
            null
        }
    }

    /**
     * Lấy danh sách bài học kèm tìm kiếm và lọc môn học
     * Sắp xếp:
     * Cấp 1: Thứ tự môn học (displayOrder tăng dần: Triết học -> CNXHKH...)
     * Cấp 2: Thứ tự bài học trong môn (lessonNo tăng dần: Bài 1, 2, ... 10)
     */
    fun getLessons(subjectId: UUID?, keyword: String?): List<AdminLessonResponse> {
        val lessons = lessonRepository.searchLessons(subjectId, keyword)
        val subjectsMap = subjectRepository.findAll().associateBy { it.id }
        val documentsMap = documentRepository.findAll().associateBy { it.id }

        val mapped = lessons.map { lesson ->
            val subject = subjectsMap[lesson.subjectId]
            val doc = lesson.documentId?.let { documentsMap[it] }
            val (sizeBytes, sizeMb) = calculateFileSize(doc)

            AdminLessonResponse(
                id = lesson.id!!,
                subjectId = lesson.subjectId,
                subjectName = subject?.name ?: "Không xác định",
                subjectCode = subject?.code ?: "UNKNOWN",
                subjectDisplayOrder = subject?.displayOrder ?: 0,
                documentId = lesson.documentId,
                fileName = doc?.fileName,
                filePath = doc?.filePath,
                fileSizeBytes = sizeBytes,
                fileSizeMb = sizeMb,
                totalPages = doc?.totalPages,
                lessonNo = lesson.lessonNo,
                title = lesson.title,
                createdAt = lesson.createdAt.format(dateFormatter)
            )
        }

        val sortedSubjects = subjectRepository.findAllByOrderByDisplayOrderAscCreatedAtAsc()
        val subjectOrderMap = sortedSubjects.mapIndexed { index, subject -> subject.id!! to index }.toMap()

        return mapped.sortedWith(
            compareBy<AdminLessonResponse> { subjectOrderMap[it.subjectId] ?: 9999 }
                .thenBy { it.lessonNo }
        )
    }

    /**
     * Chuẩn hóa tiêu đề bài học hiển thị theo định dạng: "Bài {lessonNo}: {Tên nội dung}"
     */
    fun formatLessonTitle(lessonNo: Int, rawTitle: String): String {
        val cleanTitle = rawTitle.trim().replaceFirst(Regex("^Bài\\s*\\d+\\s*[:\\.\\-]?\\s*", RegexOption.IGNORE_CASE), "").trim()
        return if (cleanTitle.isNotEmpty()) "Bài $lessonNo: $cleanTitle" else "Bài $lessonNo"
    }

    /**
     * Thêm bài học mới kèm số thứ tự bài (lessonNo) và tải lên file PDF (nếu có)
     */
    @Transactional
    fun createLesson(title: String, subjectId: UUID, lessonNo: Int?, file: MultipartFile?): AdminLessonResponse {
        if (lessonNo == null || lessonNo <= 0) {
            throw IllegalArgumentException("Số thứ tự bài học phải là số nguyên dương (> 0)!")
        }

        val trimmedTitle = title.trim()
        if (trimmedTitle.isEmpty()) {
            throw IllegalArgumentException("Vui lòng nhập tên bài học!")
        }

        val subject = subjectRepository.findById(subjectId).orElseThrow {
            IllegalArgumentException("Vui lòng chọn môn học hợp lệ!")
        }

        val existingLesson = lessonRepository.findBySubjectIdAndLessonNo(subjectId, lessonNo)
        if (existingLesson != null) {
            throw IllegalArgumentException("Số thứ tự bài học $lessonNo đã được sử dụng bởi bài '${existingLesson.title}' trong môn này!")
        }

        var savedDoc: Document? = null

        // Xử lý upload file PDF nếu được cung cấp
        if (file != null && !file.isEmpty) {
            savedDoc = handleFileUpload(file, subject.code, subject.id!!)
        }

        val formattedTitle = formatLessonTitle(lessonNo, trimmedTitle)
        val actorId = SecurityContextHelper.getCurrentUserId()

        val newLesson = Lesson(
            subjectId = subjectId,
            documentId = savedDoc?.id,
            lessonNo = lessonNo,
            title = formattedTitle,
            createdBy = actorId,
            updatedBy = actorId
        )
        val savedLesson = lessonRepository.save(newLesson)

        val fileDesc = if (savedDoc != null) " (kèm tài liệu ${savedDoc.fileName})" else ""
        systemLogService?.recordLog(
            module = "LESSON",
            action = "CREATE",
            description = "Thêm bài học \"${savedLesson.title}\" thuộc môn ${subject.name}$fileDesc",
            targetType = "LESSON",
            targetId = savedLesson.id,
            targetLabel = savedLesson.title
        )

        val (createdSizeBytes, createdSizeMb) = calculateFileSize(savedDoc)
        return AdminLessonResponse(
            id = savedLesson.id!!,
            subjectId = savedLesson.subjectId,
            subjectName = subject.name,
            subjectCode = subject.code,
            subjectDisplayOrder = subject.displayOrder,
            documentId = savedDoc?.id,
            fileName = savedDoc?.fileName,
            filePath = savedDoc?.filePath,
            fileSizeBytes = createdSizeBytes,
            fileSizeMb = createdSizeMb,
            totalPages = savedDoc?.totalPages,
            lessonNo = savedLesson.lessonNo,
            title = savedLesson.title,
            createdAt = savedLesson.createdAt.format(dateFormatter)
        )
    }

    /**
     * Cập nhật thông tin bài học (và cập nhật hoặc gỡ bỏ file PDF nếu được yêu cầu)
     */
    @Transactional
    fun updateLesson(
        id: UUID,
        title: String?,
        subjectId: UUID?,
        lessonNo: Int?,
        file: MultipartFile?,
        removeFile: Boolean? = false
    ): AdminLessonResponse {
        val lesson = lessonRepository.findById(id).orElseThrow {
            IllegalArgumentException("Không tìm thấy bài học với ID: $id")
        }

        // 1. Kiểm tra môn học mới (nếu có đổi môn)
        val originalSubjectId = lesson.subjectId
        val targetSubjectId = subjectId ?: originalSubjectId
        val isChangingSubject = targetSubjectId != originalSubjectId
        if (isChangingSubject) {
            if (!subjectRepository.existsById(targetSubjectId)) {
                throw IllegalArgumentException("Vui lòng chọn môn học hợp lệ!")
            }
            lesson.subjectId = targetSubjectId
        }

        // 2. Kiểm tra xung đột số thứ tự bài học (lessonNo)
        var conflictingLesson: Lesson? = null
        val oldLessonNo = lesson.lessonNo
        val desiredLessonNo = lessonNo ?: oldLessonNo

        if (lessonNo != null && lessonNo <= 0) {
            throw IllegalArgumentException("Số thứ tự bài học phải là số nguyên dương (> 0)!")
        }

        if (desiredLessonNo != oldLessonNo || isChangingSubject) {
            val existing = lessonRepository.findBySubjectIdAndLessonNo(targetSubjectId, desiredLessonNo)
            if (existing != null && existing.id != lesson.id) {
                if (!isChangingSubject) {
                    // Cùng môn học: kích hoạt chế độ tự động hoán đổi (auto-swap)
                    conflictingLesson = existing
                } else {
                    throw IllegalArgumentException("Môn học mới đã có bài số $desiredLessonNo ('${existing.title}')!")
                }
            }
        }

        // 3. Nếu hoán đổi trong cùng môn: tạm thời gán conflictingLesson sang số tạm lớn để tránh trùng uq_lessons_subject_no
        if (conflictingLesson != null) {
            val maxNo = (lessonRepository.findTopBySubjectIdOrderByLessonNoDesc(targetSubjectId)?.lessonNo ?: 100)
            val tempNo = maxNo + 1000
            conflictingLesson.lessonNo = tempNo
            lessonRepository.saveAndFlush(conflictingLesson)
        }

        // 4. Cập nhật lessonNo mới cho bài hiện tại
        if (lessonNo != null) {
            lesson.lessonNo = lessonNo
        }

        // 5. Cập nhật tiêu đề bài học
        if (title != null) {
            val trimmedTitle = title.trim()
            if (trimmedTitle.isEmpty()) {
                throw IllegalArgumentException("Vui lòng nhập tên bài học!")
            }
            lesson.title = formatLessonTitle(lesson.lessonNo, trimmedTitle)
        } else if (lessonNo != null) {
            lesson.title = formatLessonTitle(lesson.lessonNo, lesson.title)
        }

        val subject = subjectRepository.findById(lesson.subjectId).orElseThrow {
            IllegalArgumentException("Không tìm thấy môn học liên kết!")
        }

        // 6. Xử lý tệp PDF
        var oldDocIdToDelete: UUID? = null
        if (removeFile == true) {
            oldDocIdToDelete = lesson.documentId
            lesson.documentId = null
        } else if (file != null && !file.isEmpty) {
            // Nếu người dùng tải lên file PDF mới thay thế
            oldDocIdToDelete = lesson.documentId
            val newDoc = handleFileUpload(file, subject.code, subject.id!!)
            lesson.documentId = newDoc.id
        }

        // 7. Lưu bài đang sửa (lúc này lesson chiếm lessonNo mới và giải phóng oldLessonNo)
        lesson.updatedBy = SecurityContextHelper.getCurrentUserId()
        val savedLesson = lessonRepository.saveAndFlush(lesson)

        if (oldDocIdToDelete != null && lessonRepository.countByDocumentId(oldDocIdToDelete) == 0L) {
            deleteDocumentAndFile(oldDocIdToDelete)
        }

        // 8. Nếu có hoán đổi: gán oldLessonNo và đồng bộ tiêu đề cho conflictingLesson
        if (conflictingLesson != null) {
            conflictingLesson.lessonNo = oldLessonNo
            conflictingLesson.title = formatLessonTitle(oldLessonNo, conflictingLesson.title)
            lessonRepository.saveAndFlush(conflictingLesson)
        }

        val doc = savedLesson.documentId?.let { documentRepository.findById(it).orElse(null) }
        val (updatedSizeBytes, updatedSizeMb) = calculateFileSize(doc)

        systemLogService?.recordLog(
            module = "LESSON",
            action = "UPDATE",
            description = "Cập nhật bài học \"${savedLesson.title}\" (môn ${subject.name})",
            targetType = "LESSON",
            targetId = savedLesson.id,
            targetLabel = savedLesson.title
        )

        return AdminLessonResponse(
            id = savedLesson.id!!,
            subjectId = savedLesson.subjectId,
            subjectName = subject.name,
            subjectCode = subject.code,
            subjectDisplayOrder = subject.displayOrder,
            documentId = doc?.id,
            fileName = doc?.fileName,
            filePath = doc?.filePath,
            fileSizeBytes = updatedSizeBytes,
            fileSizeMb = updatedSizeMb,
            totalPages = doc?.totalPages,
            lessonNo = savedLesson.lessonNo,
            title = savedLesson.title,
            createdAt = savedLesson.createdAt.format(dateFormatter)
        )
    }

    /**
     * Xóa bài học (và tài liệu liên kết)
     */
    @Transactional
    fun deleteLesson(id: UUID): ApiResponse {
        val lesson = lessonRepository.findById(id).orElseThrow {
            IllegalArgumentException("Không tìm thấy bài học với ID: $id")
        }

        val docId = lesson.documentId
        val lessonTitle = lesson.title
        lessonRepository.delete(lesson)
        lessonRepository.flush()

        if (docId != null && lessonRepository.countByDocumentId(docId) == 0L) {
            deleteDocumentAndFile(docId)
        }

        systemLogService.recordLog(
            module = "LESSON",
            action = "DELETE",
            description = "Xóa bài học \"$lessonTitle\"",
            targetType = "LESSON",
            targetId = id,
            targetLabel = lessonTitle
        )

        return ApiResponse(true, "Đã xóa bài học thành công.")
    }

    /**
     * Gắn hoặc gỡ tài liệu PDF có sẵn từ kho tài liệu vào bài học
     */
    @Transactional
    fun attachDocument(lessonId: UUID, documentId: UUID?): AdminLessonResponse {
        val lesson = lessonRepository.findById(lessonId).orElseThrow {
            IllegalArgumentException("Không tìm thấy bài học với ID: $lessonId")
        }
        val subject = subjectRepository.findById(lesson.subjectId).orElseThrow {
            IllegalArgumentException("Không tìm thấy môn học liên kết!")
        }

        val doc = if (documentId != null) {
            val found = documentRepository.findById(documentId).orElseThrow {
                IllegalArgumentException("Không tìm thấy tài liệu với ID: $documentId")
            }
            if (found.subjectId != lesson.subjectId) {
                throw IllegalArgumentException("Tài liệu không thuộc cùng môn học với bài học này!")
            }
            found
        } else {
            null
        }

        lesson.documentId = doc?.id
        lesson.updatedBy = SecurityContextHelper.getCurrentUserId()
        val savedLesson = lessonRepository.saveAndFlush(lesson)

        val actionDesc = if (doc != null) {
            "Gắn tài liệu \"${doc.fileName}\" vào bài học \"${savedLesson.title}\""
        } else {
            "Gỡ tài liệu khỏi bài học \"${savedLesson.title}\""
        }
        systemLogService.recordLog(
            module = "LESSON",
            action = "UPDATE",
            description = actionDesc,
            targetType = "LESSON",
            targetId = savedLesson.id,
            targetLabel = savedLesson.title
        )

        val (sizeBytes, sizeMb) = calculateFileSize(doc)
        return AdminLessonResponse(
            id = savedLesson.id!!,
            subjectId = savedLesson.subjectId,
            subjectName = subject.name,
            subjectCode = subject.code,
            subjectDisplayOrder = subject.displayOrder,
            documentId = doc?.id,
            fileName = doc?.fileName,
            filePath = doc?.filePath,
            fileSizeBytes = sizeBytes,
            fileSizeMb = sizeMb,
            totalPages = doc?.totalPages,
            lessonNo = savedLesson.lessonNo,
            title = savedLesson.title,
            createdAt = savedLesson.createdAt.format(dateFormatter)
        )
    }

    private fun deleteDocumentAndFile(docId: UUID) {
        val oldDoc = documentRepository.findById(docId).orElse(null)
        FileStorageHelper.deletePhysicalFile(oldDoc?.filePath)
        documentRepository.deleteById(docId)
    }

    private fun calculateFileSize(doc: Document?): Pair<Long?, Double?> {
        if (doc == null) return Pair(null, null)
        return FileStorageHelper.calculateFileSize(doc.filePath, doc.fileName)
    }

    /**
     * Hàm phụ trợ xử lý upload (tái sử dụng FileStorageHelper.validateAndStorePdf), tự động đếm số trang PDF
     */
    private fun handleFileUpload(file: MultipartFile, subjectCode: String, subjectId: UUID): Document {
        val (destFile, originalName, publicPath) = FileStorageHelper.validateAndStorePdf(file, subjectCode)

        // Tự động đếm số trang PDF của tệp vừa tải lên
        val pageCount = extractPdfTotalPages(destFile)

        // Lưu thực thể Document vào CSDL kèm total_pages tự động
        val actorId = SecurityContextHelper.getCurrentUserId()
        val document = Document(
            subjectId = subjectId,
            fileName = originalName,
            filePath = publicPath,
            totalPages = pageCount,
            createdAt = LocalDateTime.now(),
            updatedAt = LocalDateTime.now(),
            createdBy = actorId,
            updatedBy = actorId
        )
        return documentRepository.save(document)
    }
}
