import '../config/api_endpoints.dart';
import '../models/chat_lookup_model.dart';
import 'api_client.dart';

// =========================================================================================
// [TÊN FILE: chat_service.dart]
// [VỊ TRÍ]: lib/services/chat_service.dart
// [MỤC ĐÍCH]: Gọi API Tra cứu AI (/api/chat/ask) qua Backend Spring Boot.
// =========================================================================================

class ChatService {
  final ApiClient _apiClient;

  ChatService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<ChatAskResultModel> askQuestion(String question, {int limit = 5}) async {
    final response = await _apiClient.post(
      ApiEndpoints.chatAskAPI,
      body: {
        'question': question,
        'limit': limit,
      },
      timeout: const Duration(seconds: 120),
    );

    if (response is Map<String, dynamic>) {
      return ChatAskResultModel.fromJson(response);
    }
    throw Exception('Phản hồi từ hệ thống tra cứu AI không hợp lệ.');
  }
}
