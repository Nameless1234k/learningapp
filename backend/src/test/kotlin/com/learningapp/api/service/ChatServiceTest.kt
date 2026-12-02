package com.learningapp.api.service

import com.learningapp.api.dto.chat.ChatAskRequest
import com.learningapp.api.dto.chat.RagAskPayload
import com.learningapp.api.dto.chat.RagAskResponse
import com.learningapp.api.dto.chat.RagSourceChunk
import com.learningapp.api.entity.Document
import com.learningapp.api.entity.Lesson
import com.learningapp.api.entity.Subject
import com.learningapp.api.exception.AiServiceUnavailableException
import com.learningapp.api.repository.DocumentRepository
import com.learningapp.api.repository.LessonRepository
import com.learningapp.api.repository.SubjectRepository
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.extension.ExtendWith
import org.mockito.Mock
import org.mockito.Mockito.`when`
import org.mockito.junit.jupiter.MockitoExtension
import java.util.UUID

@ExtendWith(MockitoExtension::class)
class ChatServiceTest {

    @Mock
    private lateinit var ragClient: RagClient

    @Mock
    private lateinit var subjectRepository: SubjectRepository

    @Mock
    private lateinit var documentRepository: DocumentRepository

    @Mock
    private lateinit var lessonRepository: LessonRepository

    private lateinit var chatService: ChatService

    private val trietSubjectId = UUID.randomUUID()
    private val trietDocId = UUID.randomUUID()
    private val trietLessonId = UUID.randomUUID()

    @BeforeEach
    fun setUp() {
        chatService = ChatService(ragClient, subjectRepository, documentRepository, lessonRepository)
    }

    @Test
    @DisplayName("askQuestion: maps RAG sources to matching subject/document/lesson and deduplicates same page")
    fun askQuestion_mapsAndDeduplicatesCitations() {
        val subject = Subject(id = trietSubjectId, code = "TRIET_HOC", name = "Triết học Mác - Lênin", displayOrder = 1)
        val doc = Document(
            id = trietDocId,
            subjectId = trietSubjectId,
            fileName = "1793116940973_TRIET_BAI1.pdf",
            filePath = "/api/documents/files/TRIET_HOC/1793116940973_TRIET_BAI1.pdf"
        )
        val lesson = Lesson(
            id = trietLessonId,
            subjectId = trietSubjectId,
            documentId = trietDocId,
            lessonNo = 1,
            title = "Khái lược về Triết học"
        )

        `when`(subjectRepository.findAll()).thenReturn(listOf(subject))
        `when`(documentRepository.findAll()).thenReturn(listOf(doc))
        `when`(lessonRepository.findAll()).thenReturn(listOf(lesson))

        val payload = RagAskPayload(question = "Phân biệt vật chất và ý thức", limit = 5, danhMuc = null)
        `when`(ragClient.ask(payload)).thenReturn(
            RagAskResponse(
                answer = "Vật chất có trước, ý thức có sau.",
                sources = listOf(
                    RagSourceChunk(
                        noiDung = "Vật chất quyết định nguồn gốc của ý thức...",
                        nguon = "C:\\Users\\LE ANH HUY\\Desktop\\dataset_pdf\\triết học mác-lê nin\\triết học mác-lênin.pdf",
                        trang = 20,
                        danhMuc = "triết học mác-lê nin",
                        score = 0.85
                    ),
                    RagSourceChunk(
                        noiDung = "Trùng trang 20...",
                        nguon = "C:\\Users\\LE ANH HUY\\Desktop\\dataset_pdf\\triết học mác-lê nin\\triết học mác-lênin.pdf",
                        trang = 20,
                        danhMuc = "triết học mác-lê nin",
                        score = 0.72
                    ),
                    RagSourceChunk(
                        noiDung = "Nguồn gốc của ý thức...",
                        nguon = "C:\\Users\\LE ANH HUY\\Desktop\\dataset_pdf\\triết học mác-lê nin\\triết học mác-lênin.pdf",
                        trang = 15,
                        danhMuc = "triết học mác-lê nin",
                        score = 0.70
                    )
                )
            )
        )

        val result = chatService.askQuestion(ChatAskRequest(question = "  Phân biệt vật chất và ý thức  "))

        assertEquals("Vật chất có trước, ý thức có sau.", result.answer)
        assertEquals(2, result.citations.size)
        assertEquals("Triết học Mác - Lênin", result.citations[0].title)
        assertEquals("Bài 1 - tr. 20", result.citations[0].lessonLabel)
        assertEquals(20, result.citations[0].page)
        assertEquals("/api/documents/$trietDocId/file", result.citations[0].filePath)
        assertNotNull(result.primaryDocument)
        assertEquals(trietDocId, result.primaryDocument?.documentId)
    }

    @Test
    @DisplayName("askQuestion: rejects blank question")
    fun askQuestion_rejectsBlank() {
        assertThrows(IllegalArgumentException::class.java) {
            chatService.askQuestion(ChatAskRequest(question = "   "))
        }
    }

    @Test
    @DisplayName("askQuestion: propagates AiServiceUnavailableException when AI server unreachable")
    fun askQuestion_propagatesUnavailable() {
        val payload = RagAskPayload(question = "Test", limit = 5, danhMuc = null)
        `when`(ragClient.ask(payload)).thenThrow(AiServiceUnavailableException("Offline"))

        assertThrows(AiServiceUnavailableException::class.java) {
            chatService.askQuestion(ChatAskRequest(question = "Test"))
        }
    }

    @Test
    @DisplayName("checkHealth: returns ragServerOk status from RagClient")
    fun checkHealth_returnsRagStatus() {
        `when`(ragClient.checkHealth()).thenReturn(true)
        `when`(ragClient.baseUrl()).thenReturn("http://10.10.10.2:8000")

        val health = chatService.checkHealth()

        assertTrue(health.backendOk)
        assertTrue(health.ragServerOk)
        assertEquals("http://10.10.10.2:8000", health.ragBaseUrl)
    }
}
