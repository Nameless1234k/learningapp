import '../config/api_endpoints.dart';
import '../models/practice_model.dart';
import 'api_client.dart';
import 'user_session.dart';

// =========================================================================================
// [TÊN FILE: practice_service.dart]
// [VỊ TRÍ]: lib/services/practice_service.dart
// [MỤC ĐÍCH]: Tầng dịch vụ (Service) gọi các REST API cho Phân hệ Luyện tập.
// =========================================================================================

class PracticeService {
  final ApiClient _apiClient;

  PracticeService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Lấy danh sách đề thi kèm đề mới nhất và điểm cao nhất của người dùng
  Future<PracticeDashboardModel> getDashboard({String? filter}) async {
    final userId = UserSession.currentUserId;
    final queryParams = <String, String>{};
    if (userId != null && userId.isNotEmpty) {
      queryParams['userId'] = userId;
    }
    if (filter != null && filter.isNotEmpty) {
      queryParams['filter'] = filter;
    }

    final uri = Uri.parse(ApiEndpoints.practiceDashboardAPI).replace(
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
    final response = await _apiClient.get(uri.toString());
    if (response is Map<String, dynamic>) {
      return PracticeDashboardModel.fromJson(response);
    }
    throw Exception('Dữ liệu luyện tập không hợp lệ');
  }

  /// Lấy toàn bộ câu hỏi và đáp án để bắt đầu làm bài thi
  Future<PracticePlayQuizModel> getQuizPlay(String quizSetId) async {
    final url = '${ApiEndpoints.practicePlayExamAPI}/$quizSetId/play';
    final response = await _apiClient.get(url);
    if (response is Map<String, dynamic>) {
      return PracticePlayQuizModel.fromJson(response);
    }
    throw Exception('Không thể tải câu hỏi của bộ đề');
  }

  /// Nộp bài làm trắc nghiệm và nhận về kết quả điểm số
  Future<QuizResultModel> submitQuiz({
    required String quizSetId,
    required List<Map<String, dynamic>> answers,
    int? timeSpentSeconds,
  }) async {
    final userId = UserSession.currentUserId;
    if (userId == null || userId.isEmpty) {
      throw Exception('Vui lòng đăng nhập để nộp bài thi');
    }

    final url = '${ApiEndpoints.practiceSubmitExamAPI}/$quizSetId/submit?userId=$userId';
    final body = {
      'quizSetId': quizSetId,
      'timeSpentSeconds': ?timeSpentSeconds,
      'answers': answers,
    };

    final response = await _apiClient.post(url, body: body);
    if (response is Map<String, dynamic>) {
      return QuizResultModel.fromJson(response);
    }
    throw Exception('Nộp bài thi thất bại');
  }

  /// Lấy danh sách các lần làm bài của người dùng đối với một bộ đề
  Future<List<QuizAttemptSummaryModel>> getExamAttempts(String quizSetId) async {
    final userId = UserSession.currentUserId;
    if (userId == null || userId.isEmpty) {
      throw Exception('Vui lòng đăng nhập để xem lịch sử làm bài');
    }

    final url = '${ApiEndpoints.practicePlayExamAPI}/$quizSetId/attempts?userId=$userId';
    final response = await _apiClient.get(url);
    if (response is List) {
      return response
          .map((e) => QuizAttemptSummaryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Không thể tải lịch sử làm bài');
  }

  /// Lấy chi tiết kết quả và lời giải của một lần làm bài đã lưu
  Future<QuizResultModel> getAttemptReview(String attemptId) async {
    final userId = UserSession.currentUserId;
    if (userId == null || userId.isEmpty) {
      throw Exception('Vui lòng đăng nhập để xem lời giải');
    }

    final url = '${ApiEndpoints.practiceAttemptReviewAPI}/$attemptId/review?userId=$userId';
    final response = await _apiClient.get(url);
    if (response is Map<String, dynamic>) {
      return QuizResultModel.fromJson(response);
    }
    throw Exception('Không thể tải lời giải bài thi');
  }
}
