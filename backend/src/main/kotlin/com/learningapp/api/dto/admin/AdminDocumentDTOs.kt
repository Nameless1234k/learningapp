package com.learningapp.api.dto.admin

import java.util.UUID

data class AdminDocumentResponse(
    val id: UUID,
    val subjectId: UUID,
    val subjectName: String,
    val subjectCode: String,
    val fileName: String,
    val filePath: String?,
    val totalPages: Int?,
    val fileSizeBytes: Long? = null,
    val fileSizeMb: Double? = null,
    val linkedLessonsCount: Long = 0,
    val createdAt: String,
    val updatedAt: String
)

data class AttachLessonDocumentRequest(
    val documentId: UUID? = null
)
