package com.learningapp.api.repository

import com.learningapp.api.entity.UserSetting
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.data.jpa.repository.Modifying
import org.springframework.data.jpa.repository.Query
import org.springframework.data.repository.query.Param
import org.springframework.stereotype.Repository
import java.util.UUID

@Repository
interface UserSettingRepository : JpaRepository<UserSetting, UUID> {
    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("DELETE FROM UserSetting s WHERE s.userId IN :userIds")
    fun deleteByUserIdIn(@Param("userIds") userIds: Collection<UUID>)
}
