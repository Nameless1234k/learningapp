package com.learningapp.api.repository

import com.learningapp.api.entity.SystemLogFilterOption
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.stereotype.Repository
import java.util.UUID

/**
 * [TÊN FILE]: SystemLogFilterOptionRepository.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/repository/SystemLogFilterOptionRepository.kt
 * [TẦNG KIẾN TRÚC]: Repository Layer (Spring Data JPA)
 * [MỤC ĐÍCH]: Truy vấn danh mục bộ lọc Lịch sử hệ thống đang kích hoạt từ Database theo thứ tự hiển thị.
 */
@Repository
interface SystemLogFilterOptionRepository : JpaRepository<SystemLogFilterOption, UUID> {
    fun findByIsActiveTrueOrderByDisplayOrderAscCreatedAtAsc(): List<SystemLogFilterOption>
}
