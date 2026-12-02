import '../config/api_endpoints.dart';
import '../models/notification_model.dart';
import 'api_client.dart';

// =========================================================================================
// [TÊN FILE: notification_service.dart]
// [VỊ TRÍ]: lib/services/notification_service.dart
// [TẦNG KIẾN TRÚC]: Service (Tầng giao tiếp API Backend - Mô hình MVC)
// [MỤC ĐÍCH]: Thực hiện các yêu cầu HTTP tới backend liên quan đến thông báo.
// =========================================================================================

class NotificationService {
  final ApiClient _apiClient;

  NotificationService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Lấy danh sách thông báo theo userId (mặc định tối đa 30 thông báo gần nhất)
  Future<List<NotificationModel>> getNotifications(String userId, {int limit = 30}) async {
    final url = '${ApiEndpoints.notificationsAPI}?userId=$userId&limit=$limit';
    final List data = await _apiClient.get(url);
    return data.map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Kiểm tra số lượng thông báo chưa đọc để hiển thị chấm vàng trên chuông
  Future<Map<String, dynamic>> getUnreadCount(String userId) async {
    try {
      final url = '${ApiEndpoints.notificationsUnreadCountAPI}?userId=$userId';
      final Map<String, dynamic> data = await _apiClient.get(url);
      return {
        'unreadCount': (data['unreadCount'] as num?)?.toInt() ?? 0,
        'hasUnread': data['hasUnread'] == true,
      };
    } catch (_) {
      return {'unreadCount': 0, 'hasUnread': false};
    }
  }

  /// Đánh dấu tất cả thông báo của người dùng là đã đọc khi mở chuông
  Future<bool> markAllAsRead(String userId) async {
    try {
      final url = '${ApiEndpoints.notificationsMarkReadAPI}?userId=$userId';
      await _apiClient.put(url);
      return true;
    } catch (_) {
      return false;
    }
  }
}
