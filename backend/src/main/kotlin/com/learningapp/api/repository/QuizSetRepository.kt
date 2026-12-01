package com.learningapp.api.repository

import com.learningapp.api.entity.QuizSet
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.data.jpa.repository.Query
import org.springframework.data.repository.query.Param
import org.springframework.stereotype.Repository
import java.util.UUID

@Repository
interface QuizSetRepository : JpaRepository<QuizSet, UUID> {
    fun findBySubjectIdOrderByCreatedAtDesc(subjectId: UUID): List<QuizSet>
    fun countBySubjectId(subjectId: UUID): Long

    @Query("""
        SELECT DISTINCT qs FROM QuizSet qs 
        LEFT JOIN Subject s ON qs.subjectId = s.id 
        WHERE (:subjectId IS NULL OR qs.subjectId = :subjectId)
        AND (:keyword IS NULL OR :keyword = '' 
             OR LOWER(qs.title) LIKE LOWER(CONCAT('%', :keyword, '%'))
             OR (s.name IS NOT NULL AND LOWER(s.name) LIKE LOWER(CONCAT('%', :keyword, '%'))))
        ORDER BY qs.createdAt DESC
    """)
    fun searchQuizSets(@Param("subjectId") subjectId: UUID?, @Param("keyword") keyword: String?): List<QuizSet>
}
