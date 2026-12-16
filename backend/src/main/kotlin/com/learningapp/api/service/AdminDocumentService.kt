package com.learningapp.api.service

import com.learningapp.api.dto.ApiResponse
import com.learningapp.api.dto.admin.AdminDocumentResponse
import com.learningapp.api.entity.Document
import com.learningapp.api.entity.Subject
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

/**
 * =========================================================================================
 * [TÊN FILE]: AdminDocumentService.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/service/AdminDocumentService.kt
 * [TẦNG KIẾN TRÚC]: Service (Nghiệp vụ Thư viện Tài liệu PDF dành cho Giảng viên - MVC)
 * [MỤC ĐÍCH]:
 * - Cung cấp CRUD tài liệu PDF độc lập theo môn học cho vai trò LECTURER.
 * - Tái sử dụng FileStorageHelper (validateAndStorePdf, deletePhysicalFile, calculateFileSize)
 *   theo triết lý Ponytail DRY, tránh trùng lặp với AdminLessonService.
 * - Khi xóa tài liệu, chủ động gỡ liên kết ở bảng lessons (ON DELETE SET NULL).
 * =========================================================================================
 */
@Service
class AdminDocumentService(
    private val documentRepository: DocumentRepository,
    private val subjectRepository: SubjectRepository,
    private val lessonRepository: LessonRepository,
    private val systemLogService: SystemLogService
) {
    private val dateFormatter = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")

    fun getDocuments(subjectId: UUID?, keyword: String?): List<AdminDocumentResponse> {
        val docs = documentRepository.searchDocuments(subjectId, keyword?.trim())
        val subjectsMap = subjectRepository.findAll().associateBy { it.id }
        val lessonsByDocId = lessonRepository.findAll()
            .filter { it.documentId != null }
            .groupBy { it.documentId!! }

        return docs.map { doc ->
            val subject = subjectsMap[doc.subjectId]
            val linkedCount = lessonsByDocId[doc.id]?.size?.toLong() ?: 0L
            toResponse(doc, subject, linkedCount)
        }
    }

    @Transactional
    fun createDocument(subjectId: UUID, file: MultipartFile?, customFileName: String? = null): AdminDocumentResponse {
        if (file == null || file.isEmpty) {
            throw IllegalArgumentException("Vui lòng chọn file PDF tài liệu để tải lên!")
        }
        val subject = subjectRepository.findById(subjectId).orElseThrow {
            IllegalArgumentException("Vui lòng chọn môn học hợp lệ!")
        }

        val savedDoc = saveUploadedPdf(file, subject, customFileName)
        systemLogService.recordLog(
            module = "DOCUMENT",
            action = "CREATE",
            description = "Tải lên tài liệu PDF \"${savedDoc.fileName}\" cho môn ${subject.name}",
            targetType = "DOCUMENT",
            targetId = savedDoc.id,
            targetLabel = savedDoc.fileName
        )
        return toResponse(savedDoc, subject, 0L)
    }

    @Transactional
    fun updateDocument(
        id: UUID,
        subjectId: UUID?,
        customFileName: String?,
        file: MultipartFile?
    ): AdminDocumentResponse {
        val doc = documentRepository.findById(id).orElseThrow {
            IllegalArgumentException("Không tìm thấy tài liệu với ID: $id")
        }

        val targetSubjectId = subjectId ?: doc.subjectId
        val subject = subjectRepository.findById(targetSubjectId).orElseThrow {
            IllegalArgumentException("Vui lòng chọn môn học hợp lệ!")
        }
        doc.subjectId = targetSubjectId

        if (file != null && !file.isEmpty) {
            val oldFilePath = doc.filePath
            val (storedPath, displayName, pageCount) = storePdfFile(file, subject.code, customFileName)
            doc.fileName = displayName
            doc.filePath = storedPath
            doc.totalPages = pageCount
            FileStorageHelper.deletePhysicalFile(oldFilePath)
        } else if (!customFileName.isNullOrBlank()) {
            val trimmed = customFileName.trim()
            doc.fileName = if (trimmed.lowercase().endsWith(".pdf")) trimmed else "$trimmed.pdf"
        }

        doc.updatedAt = LocalDateTime.now()
        doc.updatedBy = SecurityContextHelper.getCurrentUserId()
        val saved = documentRepository.save(doc)
        val linkedCount = lessonRepository.countByDocumentId(saved.id!!)

        systemLogService.recordLog(
            module = "DOCUMENT",
            action = "UPDATE",
            description = "Cập nhật tài liệu \"${saved.fileName}\" (môn ${subject.name})",
            targetType = "DOCUMENT",
            targetId = saved.id,
            targetLabel = saved.fileName
        )
        return toResponse(saved, subject, linkedCount)
    }

    /**
     * Xóa tài liệu PDF: chủ động gỡ liên kết ở các bài học đang trỏ tới tài liệu này (tương ứng ON DELETE SET NULL)
     * rồi xóa file vật lý và bản ghi trong bảng documents.
     */
    @Transactional
    fun deleteDocument(id: UUID): ApiResponse {
        val doc = documentRepository.findById(id).orElseThrow {
            IllegalArgumentException("Không tìm thấy tài liệu với ID: $id")
        }

        val linkedLessons = lessonRepository.findByDocumentId(id)
        if (linkedLessons.isNotEmpty()) {
            linkedLessons.forEach { it.documentId = null }
            lessonRepository.saveAllAndFlush(linkedLessons)
        }

        val fileName = doc.fileName
        FileStorageHelper.deletePhysicalFile(doc.filePath)
        documentRepository.deleteById(id)
        documentRepository.flush()

        val unlinkInfo = if (linkedLessons.isNotEmpty()) {
            " (đã gỡ liên kết khỏi ${linkedLessons.size} bài học)"
        } else {
            ""
        }

        systemLogService.recordLog(
            module = "DOCUMENT",
            action = "DELETE",
            description = "Xóa tài liệu \"$fileName\"$unlinkInfo",
            targetType = "DOCUMENT",
            targetId = id,
            targetLabel = fileName
        )

        return ApiResponse(true, "Đã xóa tài liệu thành công$unlinkInfo.")
    }

    private fun saveUploadedPdf(file: MultipartFile, subject: Subject, customFileName: String?): Document {
        val (storedPath, displayName, pageCount) = storePdfFile(file, subject.code, customFileName)
        val actorId = SecurityContextHelper.getCurrentUserId()
        val now = LocalDateTime.now()
        val doc = Document(
            subjectId = subject.id!!,
            fileName = displayName,
            filePath = storedPath,
            totalPages = pageCount,
            createdAt = now,
            updatedAt = now,
            createdBy = actorId,
            updatedBy = actorId
        )
        return documentRepository.save(doc)
    }

    private fun storePdfFile(
        file: MultipartFile,
        subjectCode: String,
        customFileName: String?
    ): Triple<String, String, Int?> {
        val (destFile, originalName, publicPath) = FileStorageHelper.validateAndStorePdf(file, subjectCode)

        val displayName = customFileName?.trim()?.takeIf { it.isNotEmpty() }?.let {
            if (it.lowercase().endsWith(".pdf")) it else "$it.pdf"
        } ?: originalName

        val pageCount = extractPdfTotalPages(destFile)
        return Triple(publicPath, displayName, pageCount)
    }

    private fun extractPdfTotalPages(file: File): Int? {
        return try {
            val doc: PDDocument = Loader.loadPDF(file)
            doc.use { it.numberOfPages }
        } catch (_: Exception) {
            null
        }
    }

    private fun toResponse(doc: Document, subject: Subject?, linkedCount: Long): AdminDocumentResponse {
        val (sizeBytes, sizeMb) = FileStorageHelper.calculateFileSize(doc.filePath, doc.fileName)
        return AdminDocumentResponse(
            id = doc.id!!,
            subjectId = doc.subjectId,
            subjectName = subject?.name ?: "Không xác định",
            subjectCode = subject?.code ?: "UNKNOWN",
            fileName = doc.fileName,
            filePath = doc.filePath,
            totalPages = doc.totalPages,
            fileSizeBytes = sizeBytes,
            fileSizeMb = sizeMb,
            linkedLessonsCount = linkedCount,
            createdAt = doc.createdAt.format(dateFormatter),
            updatedAt = doc.updatedAt.format(dateFormatter)
        )
    }
}
