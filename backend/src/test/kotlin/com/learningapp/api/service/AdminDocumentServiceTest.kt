package com.learningapp.api.service

import com.learningapp.api.entity.Document
import com.learningapp.api.entity.Lesson
import com.learningapp.api.entity.Subject
import com.learningapp.api.repository.DocumentRepository
import com.learningapp.api.repository.LessonRepository
import com.learningapp.api.repository.SubjectRepository
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.extension.ExtendWith
import org.mockito.InjectMocks
import org.mockito.Mock
import org.mockito.Mockito.*
import org.mockito.junit.jupiter.MockitoExtension
import org.springframework.web.multipart.MultipartFile
import java.util.Optional
import java.util.UUID

@ExtendWith(MockitoExtension::class)
class AdminDocumentServiceTest {

    @Mock private lateinit var documentRepository: DocumentRepository
    @Mock private lateinit var subjectRepository: SubjectRepository
    @Mock private lateinit var lessonRepository: LessonRepository
    @Mock private lateinit var systemLogService: SystemLogService

    @InjectMocks private lateinit var adminDocumentService: AdminDocumentService

    @Test
    @DisplayName("TC-DOC-01: createDocument báo lỗi khi thiếu file hoặc file không phải PDF")
    fun testCreateDocument_ValidationErrors() {
        val subjectId = UUID.randomUUID()

        val exMissing = assertThrows(IllegalArgumentException::class.java) {
            adminDocumentService.createDocument(subjectId, null)
        }
        assertEquals("Vui lòng chọn file PDF tài liệu để tải lên!", exMissing.message)

        val subject = Subject(id = subjectId, code = "TH", name = "Triết học")
        `when`(subjectRepository.findById(subjectId)).thenReturn(Optional.of(subject))

        val nonPdf = mock(MultipartFile::class.java)
        `when`(nonPdf.isEmpty).thenReturn(false)
        `when`(nonPdf.originalFilename).thenReturn("slides.pptx")

        val exNonPdf = assertThrows(IllegalArgumentException::class.java) {
            adminDocumentService.createDocument(subjectId, nonPdf)
        }
        assertEquals("Chỉ chấp nhận file định dạng PDF!", exNonPdf.message)
    }

    @Test
    @DisplayName("TC-DOC-02: deleteDocument tự động gỡ liên kết khỏi bài học đang gắn trước khi xóa tài liệu")
    fun testDeleteDocument_UnlinksLessonsFirst() {
        val docId = UUID.randomUUID()
        val subjectId = UUID.randomUUID()
        val doc = Document(
            id = docId,
            subjectId = subjectId,
            fileName = "giao_trinh.pdf",
            filePath = null
        )
        val lesson = Lesson(
            id = UUID.randomUUID(),
            subjectId = subjectId,
            documentId = docId,
            lessonNo = 1,
            title = "Bài 1: Mở đầu"
        )

        `when`(documentRepository.findById(docId)).thenReturn(Optional.of(doc))
        `when`(lessonRepository.findByDocumentId(docId)).thenReturn(listOf(lesson))

        val resp = adminDocumentService.deleteDocument(docId)

        assertTrue(resp.success)
        assertNull(lesson.documentId)
        verify(lessonRepository).saveAllAndFlush(listOf(lesson))
        verify(documentRepository).deleteById(docId)
    }
}
