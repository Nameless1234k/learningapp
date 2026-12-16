package com.learningapp.api.controller

import com.learningapp.api.constant.ApiEndpoints
import com.learningapp.api.dto.admin.SystemLogFiltersResponse
import com.learningapp.api.dto.admin.SystemLogPageResponse
import com.learningapp.api.service.SystemLogService
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*

/**
 * =========================================================================================
 * [TÊN FILE]: AdminSystemLogController.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/controller/AdminSystemLogController.kt
 * [TẦNG KIẾN TRÚC]: Controller (REST API Lịch sử hệ thống dành cho Quản trị viên - ADMIN)
 * [MỤC ĐÍCH]: Cung cấp endpoint truy vấn, lọc đa điều kiện, phân trang và lấy bộ lọc nhật ký.
 * =========================================================================================
 */
@RestController
@RequestMapping(ApiEndpoints.Admin.SYSTEM_LOGS)
@CrossOrigin(origins = ["*"])
class AdminSystemLogController(
    private val systemLogService: SystemLogService
) {
    @GetMapping
    fun getLogs(
        @RequestParam(required = false) keyword: String?,
        @RequestParam(required = false) module: String?,
        @RequestParam(required = false) action: String?,
        @RequestParam(required = false) actorRole: String?,
        @RequestParam(required = false) status: String?,
        @RequestParam(required = false) fromDate: String?,
        @RequestParam(required = false) toDate: String?,
        @RequestParam(defaultValue = "0") page: Int,
        @RequestParam(defaultValue = "20") size: Int
    ): ResponseEntity<SystemLogPageResponse> {
        val result = systemLogService.getLogs(
            keyword = keyword,
            module = module,
            action = action,
            actorRole = actorRole,
            status = status,
            fromDate = fromDate,
            toDate = toDate,
            page = page,
            size = size
        )
        return ResponseEntity.ok(result)
    }

    @GetMapping("/filters")
    fun getFilters(): ResponseEntity<SystemLogFiltersResponse> {
        return ResponseEntity.ok(systemLogService.getFilterOptions())
    }
}
