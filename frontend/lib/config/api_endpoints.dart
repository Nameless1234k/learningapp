import 'package:flutter/foundation.dart';

// =========================================================================================
// [TÊN FILE: api_endpoints.dart]
// [VỊ TRÍ]: lib/config/api_endpoints.dart
// [MỤC ĐÍCH]: Cấu hình tập trung các hằng số endpoint tĩnh (static const) của toàn bộ ứng dụng.
// Tuân thủ nghiêm ngặt mô hình MVC:
// - Chỉ chứa hằng số đường dẫn tĩnh (không chứa logic nghiệp vụ, if-else hay hàm ghép nối URL).
// - Các tham số động (path variables, query parameters) và xử lý link tải được đưa về
//   tầng Service (AdminApiService, SubjectService) và tầng Util (UrlHelper).
// =========================================================================================

class ApiEndpoints {
  // Tự động nhận diện nền tảng: Nếu chạy Web trên máy tính dùng localhost, nếu Mobile qua cáp USB (adb reverse) dùng 127.0.0.1
  static const String baseUrl = kIsWeb 
      ? 'http://localhost:8080/api' 
      : 'http://127.0.0.1:8080/api'; 
  
  // 1. Phân hệ Xác thực (Authentication)
  static const String loginAPI = '$baseUrl/auth/login';
  static const String registerAPI = '$baseUrl/auth/register';
  static const String forgotPasswordAPI = '$baseUrl/auth/forgot-password';
  static const String verifyOtpAPI = '$baseUrl/auth/verify-otp';
  static const String resetPasswordAPI = '$baseUrl/auth/reset-password';
  static const String validateTokenAPI = '$baseUrl/auth/validate-token';

  // 2. Phân hệ Trang chủ (Home Dashboard)
  static const String homeDashboardAPI = '$baseUrl/home/dashboard';

  // 3. Phân hệ Dành cho Học viên / Mobile (Subjects & Lessons)
  static const String subjectsAPI = '$baseUrl/subjects';
  static const String lessonsAPI = '$baseUrl/subjects/lessons';

  // 4. Phân hệ Quản trị Web (Admin Management)
  static const String adminUsersAPI = '$baseUrl/admin/users';
  static const String adminUsersBulkStatusAPI = '$baseUrl/admin/users/bulk-status';
  static const String adminUsersBulkDeleteAPI = '$baseUrl/admin/users/bulk-delete';
  static const String adminSubjectsAPI = '$baseUrl/admin/subjects';
  static const String adminLessonsAPI = '$baseUrl/admin/lessons';
  static const String adminDocumentsAPI = '$baseUrl/admin/documents';
  static const String adminExamsAPI = '$baseUrl/admin/exams';
  static const String adminExamsBulkDeleteAPI = '$baseUrl/admin/exams/bulk-delete';
  static const String adminNotificationsSendAPI = '$baseUrl/admin/notifications/send';
  static const String adminNotificationTypesAPI = '$baseUrl/admin/notifications/types';
  static const String adminSystemLogsAPI = '$baseUrl/admin/system-logs';
  static const String adminSystemLogFiltersAPI = '$baseUrl/admin/system-logs/filters';

  // 5. Phân hệ Tài liệu & Tệp tin (Documents & Files)
  static const String documentsAPI = '$baseUrl/documents';

  // 6. Phân hệ Cá nhân & Cài đặt (User Profile & Settings)
  static const String userProfileAPI = '$baseUrl/user/profile';
  static const String changePasswordAPI = '$baseUrl/user/change-password';
  static const String userSettingsAPI = '$baseUrl/user/settings';
  static const String userStatisticsAPI = '$baseUrl/user/statistics';

  // 7. Phân hệ Thông báo (Notifications)
  static const String notificationsAPI = '$baseUrl/notifications';
  static const String notificationsUnreadCountAPI = '$baseUrl/notifications/unread-count';
  static const String notificationsMarkReadAPI = '$baseUrl/notifications/mark-read';

  // 8. Phân hệ Luyện tập (Practice & Quiz)
  static const String practiceDashboardAPI = '$baseUrl/practice/dashboard';
  static const String practicePlayExamAPI = '$baseUrl/practice/exams'; // + '/{id}/play' | '/{id}/attempts'
  static const String practiceSubmitExamAPI = '$baseUrl/practice/exams'; // + '/{id}/submit'
  static const String practiceAttemptReviewAPI = '$baseUrl/practice/attempts'; // + '/{attemptId}/review'

  // 9. Phân hệ Tra cứu AI (AI Lookup / RAG)
  static const String chatAskAPI = '$baseUrl/chat/ask';
  static const String chatHealthAPI = '$baseUrl/chat/health';
}
