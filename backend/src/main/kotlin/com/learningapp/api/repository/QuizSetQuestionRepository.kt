package com.learningapp.api.repository

import com.learningapp.api.entity.QuizSetQuestion
import com.learningapp.api.entity.QuizSetQuestionId
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.data.jpa.repository.Modifying
import org.springframework.data.jpa.repository.Query
import org.springframework.data.repository.query.Param
import org.springframework.stereotype.Repository
import java.util.UUID

@Repository
interface QuizSetQuestionRepository : JpaRepository<QuizSetQuestion, QuizSetQuestionId> {
    fun findByQuizSetIdOrderByQuestionOrderAsc(quizSetId: UUID): List<QuizSetQuestion>

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM QuizSetQuestion qsq WHERE qsq.quizSetId = :quizSetId")
    fun deleteByQuizSetId(@Param("quizSetId") quizSetId: UUID)

    fun findByQuizSetIdIn(quizSetIds: Collection<UUID>): List<QuizSetQuestion>

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM QuizSetQuestion qsq WHERE qsq.quizSetId IN :quizSetIds")
    fun deleteByQuizSetIdIn(@Param("quizSetIds") quizSetIds: Collection<UUID>)

    fun existsByQuestionId(questionId: UUID): Boolean
}
