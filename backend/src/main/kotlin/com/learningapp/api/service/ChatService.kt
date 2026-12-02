package com.learningapp.api.service

import com.learningapp.api.dto.chat.ChatAskRequest
import com.learningapp.api.dto.chat.ChatAskResponse
import com.learningapp.api.dto.chat.ChatCitationDto
import com.learningapp.api.dto.chat.ChatHealthResponse
import com.learningapp.api.dto.chat.RagAskPayload
import com.learningapp.api.dto.chat.RagSourceChunk
import com.learningapp.api.entity.Document
import com.learningapp.api.entity.Lesson
import com.learningapp.api.entity.Subject
import com.learningapp.api.repository.DocumentRepository
import com.learningapp.api.repository.LessonRepository
import com.learningapp.api.repository.SubjectRepository
import org.springframework.stereotype.Service
import java.text.Normalizer
import java.util.Locale

@Service
class ChatService(
    private val ragClient: RagClient,
    private val subjectRepository: SubjectRepository,
    private val documentRepository: DocumentRepository,
    private val lessonRepository: LessonRepository
) {

    fun checkHealth(): ChatHealthResponse {
        val ragOk = ragClient.checkHealth()
        val url = ragClient.baseUrl()
        val msg = if (ragOk) {
            "Kết nối máy chủ AI ($url) sẵn sàng."
        } else {
            "Backend đang chạy nhưng chưa kết nối được tới máy chủ AI ($url)."
        }
        return ChatHealthResponse(
            backendOk = true,
            ragServerOk = ragOk,
            ragBaseUrl = url,
            message = msg
        )
    }

    fun askQuestion(request: ChatAskRequest): ChatAskResponse {
        val cleanQuestion = request.question.trim()
        if (cleanQuestion.isEmpty()) {
            throw IllegalArgumentException("Vui lòng nhập câu hỏi cần tra cứu.")
        }

        val ragResponse = ragClient.ask(
            RagAskPayload(
                question = cleanQuestion,
                limit = request.limit.coerceIn(1, 20),
                danhMuc = request.danhMuc?.trim()?.takeIf { it.isNotEmpty() }
            )
        )

        val subjects = subjectRepository.findAll()
        val documents = documentRepository.findAll()
        val lessons = lessonRepository.findAll()

        val mappedCitations = ragResponse.sources
            .map { chunk -> mapChunkToCitation(chunk, subjects, documents, lessons) }
            .distinctBy { "${it.title.lowercase(Locale.ROOT)}|${it.page}" }

        val primaryDoc = mappedCitations.firstOrNull { it.filePath != null } ?: mappedCitations.firstOrNull()

        return ChatAskResponse(
            answer = ragResponse.answer.trim().ifEmpty {
                "Không tìm thấy thông tin phù hợp trong giáo trình cho câu hỏi này."
            },
            citations = mappedCitations,
            primaryDocument = primaryDoc
        )
    }

    private fun mapChunkToCitation(
        chunk: RagSourceChunk,
        subjects: List<Subject>,
        documents: List<Document>,
        lessons: List<Lesson>
    ): ChatCitationDto {
        val sourceFile = chunk.nguon
            .substringAfterLast('\\')
            .substringAfterLast('/')
            .trim()
            .ifEmpty { chunk.danhMuc?.trim().orEmpty().ifEmpty { "Giáo trình lý luận chính trị" } }

        val safePage = chunk.trang.coerceAtLeast(1)
        val normalizedFileBase = normalizeText(sourceFile.substringBeforeLast('.').replace(Regex("^\\d+_"), ""))

        // 1. Thử khớp trực tiếp theo tên file PDF trong bảng documents
        val directDoc = documents.firstOrNull { doc ->
            val docBase = normalizeText(doc.fileName.substringBeforeLast('.').replace(Regex("^\\d+_"), ""))
            docBase.isNotEmpty() && (docBase == normalizedFileBase || docBase.contains(normalizedFileBase) || normalizedFileBase.contains(docBase))
        }

        // 2. Xác định môn học (từ directDoc hoặc từ danh_muc / tên file nguồn)
        val matchedSubject = directDoc?.let { doc ->
            subjects.firstOrNull { it.id == doc.subjectId }
        } ?: findMatchingSubject(chunk.danhMuc, sourceFile, subjects)

        // 3. Xác định bài học & tài liệu PDF đại diện để bấm "Mở giáo trình"
        val subjectLessons = matchedSubject?.id?.let { sid ->
            lessons.filter { it.subjectId == sid }.sortedBy { it.lessonNo }
        }.orEmpty()
        val subjectDocs = matchedSubject?.id?.let { sid ->
            documents.filter { it.subjectId == sid }
        }.orEmpty()

        val matchedLesson: Lesson? = when {
            directDoc != null -> lessons.firstOrNull { it.documentId == directDoc.id }
                ?: subjectLessons.firstOrNull { it.documentId != null }
                ?: subjectLessons.firstOrNull()
            else -> pickLessonForSubject(sourceFile, subjectLessons)
        }

        val resolvedDoc: Document? = directDoc
            ?: matchedLesson?.documentId?.let { docId -> documents.firstOrNull { it.id == docId } }
            ?: subjectDocs.firstOrNull()

        val displayTitle = matchedSubject?.name
            ?: prettyTitle(chunk.danhMuc, sourceFile)

        val lessonLabel = if (matchedLesson != null) {
            "Bài ${matchedLesson.lessonNo} - tr. $safePage"
        } else {
            "tr. $safePage"
        }

        val excerpt = chunk.noiDung.trim().replace(Regex("\\s+"), " ").let {
            if (it.length > 260) it.take(257) + "..." else it
        }

        return ChatCitationDto(
            title = displayTitle,
            lessonLabel = lessonLabel,
            sourceFile = sourceFile,
            page = safePage,
            excerpt = excerpt,
            score = chunk.score,
            subjectId = matchedSubject?.id,
            subjectName = matchedSubject?.name,
            lessonId = matchedLesson?.id,
            lessonTitle = matchedLesson?.title,
            documentId = resolvedDoc?.id,
            filePath = resolvedDoc?.id?.let { "/api/documents/$it/file" }
        )
    }

    private fun pickLessonForSubject(sourceFile: String, subjectLessons: List<Lesson>): Lesson? {
        if (subjectLessons.isEmpty()) return null
        val normalized = normalizeText(sourceFile)
        val lessonNoMatch = Regex("(?:bai|chuong)\\s*(\\d+)").find(normalized)?.groupValues?.getOrNull(1)?.toIntOrNull()
        if (lessonNoMatch != null) {
            subjectLessons.firstOrNull { it.lessonNo == lessonNoMatch }?.let { return it }
        }
        return subjectLessons.firstOrNull { it.documentId != null } ?: subjectLessons.first()
    }

    private fun findMatchingSubject(danhMuc: String?, sourceFile: String, subjects: List<Subject>): Subject? {
        if (subjects.isEmpty()) return null
        val query = normalizeText(listOfNotNull(danhMuc, sourceFile).joinToString(" "))
        if (query.isEmpty()) return null

        // Khớp theo tên hoặc code môn học
        subjects.firstOrNull { subject ->
            val normName = normalizeText(subject.name)
            val normCode = normalizeText(subject.code.replace('_', ' '))
            (normName.isNotEmpty() && (query.contains(normName) || normName.contains(query))) ||
                (normCode.isNotEmpty() && query.contains(normCode))
        }?.let { return it }

        // Khớp theo từ khóa đặc trưng các môn lý luận chính trị
        val keywordPairs = listOf(
            "triet" to listOf("triet", "mac lenin"),
            "cnxhkh" to listOf("chu nghia xa hoi", "cnxh"),
            "ktct" to listOf("kinh te chinh tri", "ktct"),
            "ls" to listOf("lich su dang", "dcsvn", "lsdcsvn"),
            "tu tuong" to listOf("tu tuong ho chi minh", "tthcm", "ho chi minh")
        )

        for ((codeHint, aliases) in keywordPairs) {
            if (aliases.any { query.contains(it) }) {
                subjects.firstOrNull { subject ->
                    val sNorm = normalizeText("${subject.code} ${subject.name}")
                    sNorm.contains(codeHint) || aliases.any { sNorm.contains(it) }
                }?.let { return it }
            }
        }
        return null
    }

    private fun prettyTitle(danhMuc: String?, sourceFile: String): String {
        val raw = danhMuc?.trim()?.takeIf { it.isNotEmpty() }
            ?: sourceFile.substringBeforeLast('.').replace('_', ' ').trim()
        if (raw.isEmpty()) return "Giáo trình"
        return raw.replaceFirstChar { ch ->
            if (ch.isLowerCase()) ch.titlecase(Locale.forLanguageTag("vi")) else ch.toString()
        }
    }

    private fun normalizeText(input: String): String {
        val decomposed = Normalizer.normalize(input, Normalizer.Form.NFD)
        return decomposed
            .replace(Regex("\\p{InCombiningDiacriticalMarks}+"), "")
            .replace('đ', 'd')
            .replace('Đ', 'D')
            .lowercase(Locale.ROOT)
            .replace(Regex("[^a-z0-9]+"), " ")
            .trim()
    }
}
