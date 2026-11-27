package com.learningapp.api.repository

import com.learningapp.api.entity.QuizAnswer
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.data.jpa.repository.Modifying
import org.springframework.data.jpa.repository.Query
import org.springframework.data.repository.query.Param
import org.springframework.stereotype.Repository
import java.util.UUID

@Repository
interface QuizAnswerRepository : JpaRepository<QuizAnswer, UUID> {
    fun findByAttemptId(attemptId: UUID): List<QuizAnswer>
    fun existsByQuestionId(questionId: UUID): Boolean

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM QuizAnswer qa WHERE qa.attemptId IN :attemptIds")
    fun deleteByAttemptIdIn(@Param("attemptIds") attemptIds: Collection<UUID>)

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM QuizAnswer qa WHERE qa.questionId = :questionId")
    fun deleteByQuestionId(@Param("questionId") questionId: UUID)
}
