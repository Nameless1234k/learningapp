package com.learningapp.api.repository

import com.learningapp.api.entity.QuestionOption
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.stereotype.Repository
import java.util.UUID

@Repository
interface QuestionOptionRepository : JpaRepository<QuestionOption, UUID> {
    fun findByQuestionIdOrderByOptionKeyAsc(questionId: UUID): List<QuestionOption>
    fun findByQuestionIdIn(questionIds: Collection<UUID>): List<QuestionOption>
    fun deleteByQuestionId(questionId: UUID)
    fun deleteByQuestionIdIn(questionIds: Collection<UUID>)
}
