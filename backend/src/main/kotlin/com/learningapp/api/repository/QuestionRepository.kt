package com.learningapp.api.repository

import com.learningapp.api.entity.Question
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.stereotype.Repository
import java.util.UUID

@Repository
interface QuestionRepository : JpaRepository<Question, UUID> {
    fun findBySubjectId(subjectId: UUID): List<Question>
    fun findByLessonId(lessonId: UUID): List<Question>
    fun countBySubjectId(subjectId: UUID): Long
}
