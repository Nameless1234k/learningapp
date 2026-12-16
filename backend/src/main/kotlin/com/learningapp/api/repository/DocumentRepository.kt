package com.learningapp.api.repository

import com.learningapp.api.entity.Document
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.data.jpa.repository.Query
import org.springframework.data.repository.query.Param
import org.springframework.stereotype.Repository
import java.util.UUID

/**
 * =========================================================================================
 * [TÊN FILE]: DocumentRepository.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/repository/
 * [TẦNG KIẾN TRÚC]: Data Access Layer (Repository / JPA DAO)
 *
 * [CHỨC NĂNG CHÍNH]:
 * - Cung cấp các thao tác truy vấn (CRUD: Thêm, Xem, Sửa, Xóa) dữ liệu bảng 'documents'.
 * - Kế thừa JpaRepository của Spring Data để có sẵn các hàm findById, save, delete...
 *
 * [MỐI LIÊN KẾT]:
 * - Document.kt: Thực thể dữ liệu thao tác.
 * - SubjectService.kt: Được gọi để truy vấn lấy thông tin file PDF của bài học.
 * =========================================================================================
 */
@Repository
interface DocumentRepository : JpaRepository<Document, UUID> {
    fun countBySubjectId(subjectId: UUID): Long

    @Query("SELECT d FROM Document d WHERE " +
           "(:subjectId IS NULL OR d.subjectId = :subjectId) AND " +
           "(:keyword IS NULL OR :keyword = '' OR LOWER(d.fileName) LIKE LOWER(CONCAT('%', :keyword, '%'))) " +
           "ORDER BY d.createdAt ASC")
    fun searchDocuments(@Param("subjectId") subjectId: UUID?, @Param("keyword") keyword: String?): List<Document>
}
