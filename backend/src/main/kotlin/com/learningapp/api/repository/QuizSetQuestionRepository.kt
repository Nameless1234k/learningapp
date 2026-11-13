package com.learningapp.api.repository

import com.learningapp.api.entity.QuizSetQuestion
import com.learningapp.api.entity.QuizSetQuestionId
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.stereotype.Repository
import java.util.UUID

@Repository
interface QuizSetQuestionRepository : JpaRepository<QuizSetQuestion, QuizSetQuestionId> {
    fun findByQuizSetIdOrderByQuestionOrderAsc(quizSetId: UUID): List<QuizSetQuestion>
    fun deleteByQuizSetId(quizSetId: UUID)
    fun findByQuizSetIdIn(quizSetIds: Collection<UUID>): List<QuizSetQuestion>
    fun deleteByQuizSetIdIn(quizSetIds: Collection<UUID>)
}
