import '../config/api_endpoints.dart';
import '../models/subject_model.dart';
import '../models/lesson_model.dart';
import 'api_client.dart';

// =========================================================================================
// [TÊN FILE: subject_service.dart]
// [VỊ TRÍ]: lib/services/subject_service.dart
// [MỤC ĐÍCH]: Tầng Service gọi API môn học, tiến độ và danh sách bài học
// =========================================================================================

class SubjectService {
  final ApiClient _apiClient;

  SubjectService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// HÀM 1: Lấy danh sách toàn bộ môn học và tiến độ hoàn thành của người dùng (Screen 9)
  Future<SubjectListModel> getSubjects({String? userId}) async {
    final query = (userId != null && userId.isNotEmpty) ? '?userId=$userId' : '';
    final data = await _apiClient.get('${ApiEndpoints.subjectsAPI}$query');
    return SubjectListModel.fromJson(data as Map<String, dynamic>);
  }

  /// HÀM 2: Lấy danh sách các bài học thuộc một môn học cụ thể
  Future<SubjectDetailModel> getSubjectLessons(String subjectId, {String? userId}) async {
    final query = (userId != null && userId.isNotEmpty) ? '?userId=$userId' : '';
    final data = await _apiClient.get('${ApiEndpoints.subjectsAPI}/$subjectId/lessons$query');
    return SubjectDetailModel.fromJson(data as Map<String, dynamic>);
  }

  /// HÀM 3: Tự động cập nhật tiến độ đọc bài học (Screen 14 / PdfViewer)
  Future<Map<String, dynamic>> updateLessonProgress({
    required String lessonId,
    required String userId,
    int pageNumber = 1,
    int totalPages = 1,
    int secondsSpent = 0,
  }) async {
    final url = '${ApiEndpoints.lessonsAPI}/$lessonId/progress?userId=$userId';
    final data = await _apiClient.post(
      url,
      body: {
        'pageNumber': pageNumber,
        'totalPages': totalPages,
        'secondsSpent': secondsSpent,
      },
    );
    return data as Map<String, dynamic>;
  }
}
