package com.learningapp.api.service

import com.learningapp.api.entity.Document
import com.learningapp.api.entity.Lesson
import com.learningapp.api.entity.Subject
import com.learningapp.api.entity.User
import com.learningapp.api.entity.UserLessonProgress
import com.learningapp.api.repository.*
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.extension.ExtendWith
import org.mockito.InjectMocks
import org.mockito.Mock
import org.mockito.Mockito.`when`
import org.mockito.junit.jupiter.MockitoExtension
import java.math.BigDecimal
import java.time.LocalDateTime
import java.util.*

@ExtendWith(MockitoExtension::class)
class HomeServiceTest {

    @Mock
    private lateinit var userRepository: UserRepository

    @Mock
    private lateinit var subjectRepository: SubjectRepository

    @Mock
    private lateinit var lessonRepository: LessonRepository

    @Mock
    private lateinit var documentRepository: DocumentRepository

    @Mock
    private lateinit var userLessonProgressRepository: UserLessonProgressRepository

    @InjectMocks
    private lateinit var homeService: HomeService

    @Test
    @DisplayName("TC-HOME-01: Người dùng mới (chưa đọc bài nào) -> Gợi ý bài đầu tiên có PDF, button 'Vào học'")
    fun testGetHomeDashboard_NewUser() {
        val userId = UUID.randomUUID()
        val user = User(
            id = userId,
            firstName = "Huy",
            lastName = "Lê Anh",
            email = "user@gmail.com",
            passwordHash = "hash"
        )
        `when`(userRepository.findById(userId)).thenReturn(Optional.of(user))
        `when`(userLessonProgressRepository.findByUserIdOrderByLastReadAtDesc(userId)).thenReturn(emptyList())

        val subId = UUID.randomUUID()
        val docId = UUID.randomUUID()
        val subject = Subject(id = subId, code = "TRIET_HOC", name = "Triết học Mác - Lênin", displayOrder = 1)
        val lesson = Lesson(id = UUID.randomUUID(), subjectId = subId, documentId = docId, lessonNo = 1, title = "Bài 1: Khái lược")
        val doc = Document(id = docId, subjectId = subId, fileName = "bai1.pdf", filePath = "/api/documents/files/bai1.pdf", totalPages = 20)

        `when`(subjectRepository.findAllByOrderByDisplayOrderAscCreatedAtAsc()).thenReturn(listOf(subject))
        `when`(lessonRepository.findBySubjectIdOrderByLessonNoAsc(subId)).thenReturn(listOf(lesson))
        `when`(documentRepository.findById(docId)).thenReturn(Optional.of(doc))

        val response = homeService.getHomeDashboard(userId)

        assertTrue(response.isNewUser)
        assertEquals("Chào mừng bạn đến với Learning App", response.greeting)
        assertEquals("Lê Anh Huy", response.userFullName)
        assertEquals("LH", response.userInitials)
        assertNotNull(response.todaySession)
        assertEquals("Vào học", response.todaySession?.buttonText)
        assertEquals("NOT_STARTED", response.todaySession?.status)
        assertEquals(20, response.todaySession?.totalPages)
    }

    @Test
    @DisplayName("TC-HOME-02: Người dùng đang học dở bài (<100%) -> Hiển thị 'Tiếp tục học'")
    fun testGetHomeDashboard_InProgress() {
        val userId = UUID.randomUUID()
        val subId = UUID.randomUUID()
        val lessonId = UUID.randomUUID()
        val docId = UUID.randomUUID()

        val user = User(id = userId, firstName = "An", lastName = "Nguyen", email = "an@gmail.com", passwordHash = "hash")
        val subject = Subject(id = subId, code = "TRIET_HOC", name = "Triết học Mác - Lênin", displayOrder = 1)
        val lesson = Lesson(id = lessonId, subjectId = subId, documentId = docId, lessonNo = 2, title = "Bài 2: Duy vật")
        val doc = Document(id = docId, subjectId = subId, fileName = "bai2.pdf", filePath = "/api/documents/files/bai2.pdf", totalPages = 30)

        val progress = UserLessonProgress(
            userId = userId,
            lessonId = lessonId,
            progressPercent = BigDecimal("50.0"),
            lastPosition = 15,
            status = "IN_PROGRESS",
            lastReadAt = LocalDateTime.now(),
            readingTimeSeconds = 45
        )

        `when`(userRepository.findById(userId)).thenReturn(Optional.of(user))
        `when`(userLessonProgressRepository.findByUserIdOrderByLastReadAtDesc(userId)).thenReturn(listOf(progress))
        `when`(lessonRepository.findById(lessonId)).thenReturn(Optional.of(lesson))
        `when`(subjectRepository.findById(subId)).thenReturn(Optional.of(subject))
        `when`(documentRepository.findById(docId)).thenReturn(Optional.of(doc))

        val response = homeService.getHomeDashboard(userId)

        assertFalse(response.isNewUser)
        assertEquals("Xin chào, An!", response.greeting)
        assertNotNull(response.todaySession)
        assertEquals("Tiếp tục học", response.todaySession?.buttonText)
        assertEquals(50.0, response.todaySession?.progressPercent)
        assertEquals(15, response.todaySession?.lastPosition)
        assertEquals(1, response.recentLessons.size)
    }

    @Test
    @DisplayName("TC-HOME-03: Hoàn thành 100% bài hiện tại -> Tự động chuyển bài tiếp theo trong cùng môn")
    fun testGetHomeDashboard_CompletedAutoAdvance() {
        val userId = UUID.randomUUID()
        val subId = UUID.randomUUID()
        val lesson1Id = UUID.randomUUID()
        val lesson2Id = UUID.randomUUID()
        val doc1Id = UUID.randomUUID()
        val doc2Id = UUID.randomUUID()

        val user = User(id = userId, firstName = "Bình", lastName = "Trần", email = "binh@gmail.com", passwordHash = "hash")
        val subject = Subject(id = subId, code = "TRIET_HOC", name = "Triết học", displayOrder = 1)
        val lesson1 = Lesson(id = lesson1Id, subjectId = subId, documentId = doc1Id, lessonNo = 1, title = "Bài 1")
        val lesson2 = Lesson(id = lesson2Id, subjectId = subId, documentId = doc2Id, lessonNo = 2, title = "Bài 2")
        val doc1 = Document(id = doc1Id, subjectId = subId, fileName = "b1.pdf", filePath = "/api/b1.pdf", totalPages = 10)
        val doc2 = Document(id = doc2Id, subjectId = subId, fileName = "b2.pdf", filePath = "/api/b2.pdf", totalPages = 15)

        val progress1 = UserLessonProgress(
            userId = userId,
            lessonId = lesson1Id,
            progressPercent = BigDecimal("100.0"),
            lastPosition = 10,
            status = "COMPLETED",
            lastReadAt = LocalDateTime.now(),
            readingTimeSeconds = 120
        )

        `when`(userRepository.findById(userId)).thenReturn(Optional.of(user))
        `when`(userLessonProgressRepository.findByUserIdOrderByLastReadAtDesc(userId)).thenReturn(listOf(progress1))
        `when`(lessonRepository.findById(lesson1Id)).thenReturn(Optional.of(lesson1))
        `when`(subjectRepository.findById(subId)).thenReturn(Optional.of(subject))
        `when`(documentRepository.findById(doc1Id)).thenReturn(Optional.of(doc1))
        `when`(documentRepository.findById(doc2Id)).thenReturn(Optional.of(doc2))
        `when`(lessonRepository.findBySubjectIdAndLessonNoGreaterThanOrderByLessonNoAsc(subId, 1)).thenReturn(listOf(lesson2))

        val response = homeService.getHomeDashboard(userId)

        assertFalse(response.isNewUser)
        assertNotNull(response.todaySession)
        assertEquals("Vào học", response.todaySession?.buttonText)
        assertEquals("Bài 2", response.todaySession?.lessonTitle)
        assertEquals(2, response.todaySession?.lessonNo)
    }

    @Test
    @DisplayName("TC-HOME-04: Ném ngoại lệ khi người dùng không tồn tại")
    fun testGetHomeDashboard_UserNotFound() {
        val nonExistentId = UUID.randomUUID()
        `when`(userRepository.findById(nonExistentId)).thenReturn(Optional.empty())

        val ex = assertThrows(IllegalArgumentException::class.java) {
            homeService.getHomeDashboard(nonExistentId)
        }
        assertEquals("Người dùng không tồn tại trong hệ thống!", ex.message)
    }
}
