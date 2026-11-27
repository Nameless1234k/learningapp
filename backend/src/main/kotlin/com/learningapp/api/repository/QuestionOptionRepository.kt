package com.learningapp.api.repository

import com.learningapp.api.entity.QuestionOption
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.data.jpa.repository.Modifying
import org.springframework.data.jpa.repository.Query
import org.springframework.data.repository.query.Param
import org.springframework.stereotype.Repository
import java.util.UUID

@Repository
interface QuestionOptionRepository : JpaRepository<QuestionOption, UUID> {
    fun findByQuestionIdOrderByOptionKeyAsc(questionId: UUID): List<QuestionOption>
    fun findByQuestionIdIn(questionIds: Collection<UUID>): List<QuestionOption>

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM QuestionOption qo WHERE qo.questionId = :questionId")
    fun deleteByQuestionId(@Param("questionId") questionId: UUID)

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM QuestionOption qo WHERE qo.questionId IN :questionIds")
    fun deleteByQuestionIdIn(@Param("questionIds") questionIds: Collection<UUID>)
}
