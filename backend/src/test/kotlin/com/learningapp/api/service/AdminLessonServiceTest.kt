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
import org.mockito.Mockito.`when`
import org.mockito.Mockito.mock
import org.mockito.junit.jupiter.MockitoExtension
import org.springframework.web.multipart.MultipartFile
import java.util.Optional
import java.util.UUID

@ExtendWith(MockitoExtension::class)
class AdminLessonServiceTest {

    @Mock
    private lateinit var lessonRepository: LessonRepository

    @Mock
    private lateinit var subjectRepository: SubjectRepository

    @Mock
    private lateinit var documentRepository: DocumentRepository

    @Mock
    private lateinit var systemLogService: SystemLogService

    @InjectMocks
    private lateinit var adminLessonService: AdminLessonService

    private val sampleSubject = Subject(
        id = UUID.randomUUID(),
        code = "TRIET_HOC",
        name = "Triết học Mác - Lênin",
        displayOrder = 1
    )

    @Test
    @DisplayName("TC01 - Báo lỗi khi tên bài học để trống")
    fun testCreateLesson_EmptyTitle_ThrowsException() {
        val ex = assertThrows(IllegalArgumentException::class.java) {
            adminLessonService.createLesson("   ", sampleSubject.id!!, 1, null)
        }
        assertEquals("Vui lòng nhập tên bài học!", ex.message)
    }

    @Test
    @DisplayName("TC01b - Báo lỗi khi số thứ tự bài học (lessonNo) <= 0 hoặc null")
    fun testCreateLesson_InvalidLessonNo_ThrowsException() {
        val ex1 = assertThrows(IllegalArgumentException::class.java) {
            adminLessonService.createLesson("Bài 1", sampleSubject.id!!, null, null)
        }
        assertEquals("Số thứ tự bài học phải là số nguyên dương (> 0)!", ex1.message)

        val ex2 = assertThrows(IllegalArgumentException::class.java) {
            adminLessonService.createLesson("Bài 1", sampleSubject.id!!, 0, null)
        }
        assertEquals("Số thứ tự bài học phải là số nguyên dương (> 0)!", ex2.message)
    }

    @Test
    @DisplayName("TC02 - Báo lỗi khi file không phải định dạng PDF")
    fun testCreateLesson_NonPdfFile_ThrowsException() {
        `when`(subjectRepository.findById(sampleSubject.id!!)).thenReturn(Optional.of(sampleSubject))

        val mockFile = mock(MultipartFile::class.java)
        `when`(mockFile.isEmpty).thenReturn(false)
        `when`(mockFile.originalFilename).thenReturn("tailieu.docx")

        val ex = assertThrows(IllegalArgumentException::class.java) {
            adminLessonService.createLesson("Bài 1", sampleSubject.id!!, 1, mockFile)
        }
        assertEquals("Chỉ chấp nhận file định dạng PDF!", ex.message)
    }

    @Test
    @DisplayName("TC03 - Báo lỗi khi file PDF vượt quá giới hạn 200MB theo sơ đồ đặc tả")
    fun testCreateLesson_FileOver200MB_ThrowsException() {
        `when`(subjectRepository.findById(sampleSubject.id!!)).thenReturn(Optional.of(sampleSubject))

        val mockFile = mock(MultipartFile::class.java)
        `when`(mockFile.isEmpty).thenReturn(false)
        `when`(mockFile.originalFilename).thenReturn("giao_trinh_nang.pdf")
        // Giả lập file 201 MB (vượt 200MB)
        `when`(mockFile.size).thenReturn(201L * 1024 * 1024)

        val ex = assertThrows(IllegalArgumentException::class.java) {
            adminLessonService.createLesson("Bài 1", sampleSubject.id!!, 1, mockFile)
        }
        assertEquals("chỉ chấp nhận file PDF tối đa 200 MB", ex.message)
    }

    @Test
    @DisplayName("TC04 - Tạo bài học thành công không kèm file và tự động chuẩn hóa định dạng 'Bài {lessonNo}: {title}'")
    fun testCreateLesson_WithoutFile_Success() {
        `when`(subjectRepository.findById(sampleSubject.id!!)).thenReturn(Optional.of(sampleSubject))

        val newLesson = Lesson(
            id = UUID.randomUUID(),
            subjectId = sampleSubject.id!!,
            documentId = null,
            lessonNo = 1,
            title = "Bài 1: Khái lược Triết học"
        )
        `when`(lessonRepository.save(org.mockito.ArgumentMatchers.any(Lesson::class.java))).thenReturn(newLesson)

        val result = adminLessonService.createLesson("Khái lược Triết học", sampleSubject.id!!, 1, null)

        assertNotNull(result)
        assertEquals("Bài 1: Khái lược Triết học", result.title)
        assertEquals(1, result.lessonNo)
        assertNull(result.documentId)
    }

    @Test
    @DisplayName("TC05 - Tự động hoán đổi (auto-swap) lessonNo khi cập nhật bài học trùng số với bài khác trong cùng môn")
    fun testUpdateLesson_AutoSwapLessonNo_Success() {
        val lessonAId = UUID.randomUUID()
        val lessonBId = UUID.randomUUID()

        val lessonA = Lesson(
            id = lessonAId,
            subjectId = sampleSubject.id!!,
            documentId = null,
            lessonNo = 10,
            title = "Bài 7: Triết học"
        )
        val lessonB = Lesson(
            id = lessonBId,
            subjectId = sampleSubject.id!!,
            documentId = null,
            lessonNo = 7,
            title = "Bài 9: Xã hội"
        )

        `when`(lessonRepository.findById(lessonAId)).thenReturn(Optional.of(lessonA))
        `when`(lessonRepository.findBySubjectIdAndLessonNo(sampleSubject.id!!, 7)).thenReturn(lessonB)
        `when`(lessonRepository.findTopBySubjectIdOrderByLessonNoDesc(sampleSubject.id!!)).thenReturn(lessonA)
        `when`(subjectRepository.findById(sampleSubject.id!!)).thenReturn(Optional.of(sampleSubject))
        `when`(lessonRepository.saveAndFlush(org.mockito.ArgumentMatchers.any(Lesson::class.java))).thenAnswer { it.arguments[0] }

        val result = adminLessonService.updateLesson(
            id = lessonAId,
            title = "Triết học",
            subjectId = sampleSubject.id,
            lessonNo = 7,
            file = null
        )

        assertNotNull(result)
        assertEquals(7, result.lessonNo)
        assertEquals(7, lessonA.lessonNo)
        // Lesson B phải được hoán đổi sang số cũ của Lesson A (là 10) và đồng bộ tiêu đề
        assertEquals(10, lessonB.lessonNo)
        assertEquals("Bài 10: Xã hội", lessonB.title)
    }

    @Test
    @DisplayName("TC06 - Chuyển môn học trong updateLesson báo lỗi nếu môn mới đã trùng lessonNo")
    fun testUpdateLesson_MoveSubjectWithConflictingNo_ThrowsException() {
        val otherSubjectId = UUID.randomUUID()
        val lessonAId = UUID.randomUUID()
        val lessonA = Lesson(
            id = lessonAId,
            subjectId = sampleSubject.id!!,
            documentId = null,
            lessonNo = 2,
            title = "Bài 2: Môn cũ"
        )
        val existingInTarget = Lesson(
            id = UUID.randomUUID(),
            subjectId = otherSubjectId,
            documentId = null,
            lessonNo = 1,
            title = "Bài 1: Môn mới"
        )

        `when`(lessonRepository.findById(lessonAId)).thenReturn(Optional.of(lessonA))
        `when`(subjectRepository.existsById(otherSubjectId)).thenReturn(true)
        `when`(lessonRepository.findBySubjectIdAndLessonNo(otherSubjectId, 1)).thenReturn(existingInTarget)

        val ex = assertThrows(IllegalArgumentException::class.java) {
            adminLessonService.updateLesson(
                id = lessonAId,
                title = null,
                subjectId = otherSubjectId,
                lessonNo = 1,
                file = null
            )
        }
        assertTrue(ex.message!!.contains("Môn học mới đã có bài số 1"))
    }
}
