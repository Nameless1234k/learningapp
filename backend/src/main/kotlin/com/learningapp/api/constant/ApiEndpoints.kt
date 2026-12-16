package com.learningapp.api.constant

/**
 * Nơi tập trung toàn bộ các endpoint của API để dễ dàng quản lý và chỉnh sửa (fix bug) sau này.
 */
object ApiEndpoints {
    const val BASE_API = "/api"

    object Auth {
        const val BASE = "$BASE_API/auth"
        const val REGISTER = "/register"
        const val LOGIN = "/login"
        const val FORGOT_PASSWORD = "/forgot-password"
        const val VERIFY_OTP = "/verify-otp"
        const val RESET_PASSWORD = "/reset-password"
        const val VALIDATE_TOKEN = "/validate-token"
    }

    object Home {
        const val BASE = "$BASE_API/home"
        const val DASHBOARD = "/dashboard"
    }

    object Subjects {
        const val BASE = "$BASE_API/subjects"
        const val GET_LESSONS = "/{id}/lessons"
        const val UPDATE_PROGRESS = "/lessons/{lessonId}/progress"
        const val NEXT_LESSON = "/lessons/{lessonId}/next"
    }

    object Documents {
        const val BASE = "$BASE_API/documents"
        const val FILES = "/files/**"
        const val FILE_BY_ID = "/{id}/file"
    }

    object Admin {
        const val BASE = "$BASE_API/admin"
        const val USERS = "$BASE/users"
        const val SUBJECTS = "$BASE/subjects"
        const val LESSONS = "$BASE/lessons"
        const val DOCUMENTS = "$BASE/documents"
        const val EXAMS = "$BASE/exams"
        const val NOTIFICATIONS = "$BASE/notifications"
        const val SYSTEM_LOGS = "$BASE/system-logs"
    }

    object UserProfile {
        const val BASE = "$BASE_API/user"
        const val PROFILE = "/profile"
        const val CHANGE_PASSWORD = "/change-password"
        const val SETTINGS = "/settings"
        const val STATISTICS = "/statistics"
    }

    object Notifications {
        const val BASE = "$BASE_API/notifications"
        const val UNREAD_COUNT = "/unread-count"
        const val MARK_READ = "/mark-read"
    }

    object Practice {
        const val BASE = "$BASE_API/practice"
        const val DASHBOARD = "/dashboard"
        const val PLAY = "/exams/{id}/play"
        const val SUBMIT = "/exams/{id}/submit"
        const val ATTEMPTS = "/exams/{id}/attempts"
        const val ATTEMPT_REVIEW = "/attempts/{attemptId}/review"
    }

    object Chat {
        const val BASE = "$BASE_API/chat"
        const val ASK = "/ask"
        const val HEALTH = "/health"
    }
}
