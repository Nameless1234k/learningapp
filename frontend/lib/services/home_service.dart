import '../config/api_endpoints.dart';
import '../models/home_dashboard_model.dart';
import 'api_client.dart';

// =========================================================================================
// [TÊN FILE: home_service.dart]
// [VỊ TRÍ]: lib/services/home_service.dart
// [MỤC ĐÍCH]: Tầng Service (Pattern MVC) gọi HTTP API Backend lấy dữ liệu Trang chủ
// =========================================================================================

class HomeService {
  final ApiClient _apiClient;

  HomeService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Lấy thông tin Trang chủ và Phiên học hôm nay theo userId
  Future<HomeDashboardModel> getDashboard(String userId) async {
    final data = await _apiClient.get('${ApiEndpoints.homeDashboardAPI}?userId=$userId');
    return HomeDashboardModel.fromJson(data as Map<String, dynamic>);
  }
}
