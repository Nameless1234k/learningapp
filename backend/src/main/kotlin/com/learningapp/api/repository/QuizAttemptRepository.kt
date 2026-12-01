package com.learningapp.api.repository

import com.learningapp.api.entity.QuizAttempt
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.data.jpa.repository.Modifying
import org.springframework.data.jpa.repository.Query
import org.springframework.data.repository.query.Param
import org.springframework.stereotype.Repository
import java.util.UUID

@Repository
interface QuizAttemptRepository : JpaRepository<QuizAttempt, UUID> {
    fun findByUserId(userId: UUID): List<QuizAttempt>

    fun findByUserIdIn(userIds: Collection<UUID>): List<QuizAttempt>

    fun findByUserIdOrderBySubmittedAtDesc(userId: UUID): List<QuizAttempt>

    fun findByUserIdAndQuizSetId(userId: UUID, quizSetId: UUID): List<QuizAttempt>

    fun findByUserIdAndQuizSetIdOrderBySubmittedAtDesc(userId: UUID, quizSetId: UUID): List<QuizAttempt>

    fun findByQuizSetIdIn(quizSetIds: Collection<UUID>): List<QuizAttempt>

    fun findTopByUserIdAndQuizSetIdOrderByScoreDesc(userId: UUID, quizSetId: UUID): QuizAttempt?

    @Query("SELECT DISTINCT qa.quizSetId FROM QuizAttempt qa WHERE qa.userId = :userId")
    fun findCompletedQuizSetIdsByUser(@Param("userId") userId: UUID): List<UUID>

    @Query("""
        SELECT qa.quizSetId, MAX(qa.score) 
        FROM QuizAttempt qa 
        WHERE qa.userId = :userId AND qa.score IS NOT NULL 
        GROUP BY qa.quizSetId
    """)
    fun findHighestScoresByUser(@Param("userId") userId: UUID): List<Array<Any>>

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM QuizAttempt qa WHERE qa.quizSetId IN :quizSetIds")
    fun deleteByQuizSetIdIn(@Param("quizSetIds") quizSetIds: Collection<UUID>)

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM QuizAttempt qa WHERE qa.userId IN :userIds")
    fun deleteByUserIdIn(@Param("userIds") userIds: Collection<UUID>)
}
