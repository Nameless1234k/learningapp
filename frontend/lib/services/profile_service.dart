import '../config/api_endpoints.dart';
import '../models/user_profile_model.dart';
import 'api_client.dart';
import 'user_session.dart';

// =========================================================================================
// [TÊN FILE: profile_service.dart]
// [VỊ TRÍ]: lib/services/profile_service.dart
// [MỤC ĐÍCH]: Tầng Service gọi HTTP API Backend cho phân hệ Cá nhân (Profile, Settings, Stats)
// =========================================================================================

class ProfileService {
  final ApiClient _apiClient;

  ProfileService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  String _getRequiredUserId() {
    final userId = UserSession.currentUserId;
    if (userId == null || userId.isEmpty) {
      throw Exception('Chưa đăng nhập');
    }
    return userId;
  }

  /// Lấy thông tin cá nhân của người dùng
  Future<UserProfileModel> getProfile() async {
    final userId = _getRequiredUserId();
    final data = await _apiClient.get('${ApiEndpoints.userProfileAPI}?userId=$userId');
    return UserProfileModel.fromJson(data as Map<String, dynamic>);
  }

  /// Cập nhật thông tin cá nhân (Họ, Tên, Số điện thoại)
  Future<UserProfileModel> updateProfile({
    required String firstName,
    required String lastName,
    String? phone,
  }) async {
    final userId = _getRequiredUserId();
    final data = await _apiClient.put(
      '${ApiEndpoints.userProfileAPI}?userId=$userId',
      body: {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'phone': phone?.trim(),
      },
    );
    final profile = UserProfileModel.fromJson(data as Map<String, dynamic>);

    // Cập nhật lại thông tin trong UserSession để các màn hình khác (Home, Drawer) tự đổi tên
    await UserSession.saveSession(
      userId: profile.id,
      token: UserSession.currentToken ?? '',
      email: profile.email,
      fullName: profile.fullName,
      role: profile.role,
    );

    return profile;
  }

  /// Đổi mật khẩu
  Future<String> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final userId = _getRequiredUserId();
    final data = await _apiClient.put(
      '${ApiEndpoints.changePasswordAPI}?userId=$userId',
      body: {
        'oldPassword': oldPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
    );
    return data?['message']?.toString() ?? 'Đổi mật khẩu thành công!';
  }

  /// Lấy thống kê trắc nghiệm theo Screen 22
  Future<UserStatisticsModel> getStatistics() async {
    final defaultStats = UserStatisticsModel(
      hasData: false,
      totalQuestions: 0,
      message: 'Chưa có thống kê',
      description:
          'Bạn chưa hoàn thành câu hỏi trắc nghiệm nào. Hãy làm bài luyện tập để theo dõi điểm số tại đây nhé!',
      subjectScores: [],
    );

    final userId = UserSession.currentUserId;
    if (userId == null || userId.isEmpty) return defaultStats;

    try {
      final data = await _apiClient.get(
        '${ApiEndpoints.userStatisticsAPI}?userId=$userId',
        timeout: const Duration(seconds: 4),
      );
      if (data is Map<String, dynamic>) {
        return UserStatisticsModel.fromJson(data);
      }
    } catch (_) {}

    return defaultStats;
  }
}
