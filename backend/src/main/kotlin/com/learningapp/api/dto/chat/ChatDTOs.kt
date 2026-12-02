package com.learningapp.api.dto.chat

import com.fasterxml.jackson.annotation.JsonProperty
import jakarta.validation.constraints.Max
import jakarta.validation.constraints.Min
import jakarta.validation.constraints.NotBlank
import java.util.UUID

// =========================================================================================
// DTOs cho phân hệ Tra cứu AI (AI Lookup / RAG)
// =========================================================================================

data class ChatAskRequest(
    @field:NotBlank(message = "Câu hỏi không được để trống.")
    val question: String,

    @field:Min(1)
    @field:Max(20)
    val limit: Int = 5,

    val danhMuc: String? = null
)

data class ChatCitationDto(
    val title: String,
    val lessonLabel: String,
    val sourceFile: String,
    val page: Int,
    val excerpt: String,
    val score: Double,
    val subjectId: UUID? = null,
    val subjectName: String? = null,
    val lessonId: UUID? = null,
    val lessonTitle: String? = null,
    val documentId: UUID? = null,
    val filePath: String? = null
)

data class ChatAskResponse(
    val answer: String,
    val citations: List<ChatCitationDto>,
    val primaryDocument: ChatCitationDto? = null
)

data class ChatHealthResponse(
    val backendOk: Boolean,
    val ragServerOk: Boolean,
    val ragBaseUrl: String,
    val message: String
)

// --- Internal DTOs giao tiếp với FastAPI RAG Server (10.10.10.2:8000) ---

data class RagAskPayload(
    val question: String,
    val limit: Int = 5,
    @JsonProperty("danh_muc")
    val danhMuc: String? = null
)

data class RagSourceChunk(
    @JsonProperty("noi_dung")
    val noiDung: String = "",
    @JsonProperty("nguon")
    val nguon: String = "",
    @JsonProperty("trang")
    val trang: Int = 1,
    @JsonProperty("danh_muc")
    val danhMuc: String? = null,
    @JsonProperty("score")
    val score: Double = 0.0
)

data class RagAskResponse(
    val answer: String = "",
    val sources: List<RagSourceChunk> = emptyList()
)
