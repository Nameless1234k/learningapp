package com.learningapp.api.repository

import com.learningapp.api.entity.SystemLog
import org.springframework.data.jpa.repository.JpaRepository
import org.springframework.data.jpa.repository.JpaSpecificationExecutor
import java.util.UUID

interface SystemLogRepository : JpaRepository<SystemLog, UUID>, JpaSpecificationExecutor<SystemLog>
