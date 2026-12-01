package com.learningapp.api.repository

import com.learningapp.api.entity.Notification
import org.springframework.data.domain.Pageable
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.data.jpa.repository.Modifying
import org.springframework.data.jpa.repository.Query
import org.springframework.data.repository.query.Param
import org.springframework.stereotype.Repository
import org.springframework.transaction.annotation.Transactional
import java.util.UUID

/**
 * =========================================================================================
 * [TÊN FILE]: NotificationRepository.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/repository/
 * [TẦNG KIẾN TRÚC]: Repository (Truy vấn CSDL Spring Data JPA)
 *  'notifications'
 * =========================================================================================
 */
@Repository
interface NotificationRepository : JpaRepository<Notification, UUID> {

    /**
     * Lấy danh sách thông báo của người dùng, sắp xếp mới nhất lên đầu, có phân trang/giới hạn
     */
    fun findByUserIdOrderByCreatedAtDesc(userId: UUID, pageable: Pageable): List<Notification>

    /**
     * Đếm số lượng thông báo chưa đọc của người dùng để quyết định hiển thị chấm vàng
     */
    fun countByUserIdAndIsReadFalse(userId: UUID): Long

    /**
     * Cập nhật tất cả thông báo chưa đọc của người dùng thành đã đọc khi người dùng bấm mở chuông
     */
    @Modifying
    @Transactional
    @Query("UPDATE Notification n SET n.isRead = true WHERE n.userId = :userId AND n.isRead = false")
    fun markAllAsReadByUserId(@Param("userId") userId: UUID): Int

    /**
     * Truy vấn trực tiếp định nghĩa ràng buộc CHECK từ PostgreSQL (chk_notifications_type)
     */
    @Query(
        value = "SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE conrelid = 'notifications'::regclass AND contype = 'c' AND conname = 'chk_notifications_type'",
        nativeQuery = true
    )
    fun findCheckConstraintDefinition(): String?

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM Notification n WHERE n.userId IN :userIds")
    fun deleteByUserIdIn(@Param("userIds") userIds: Collection<UUID>)
}
