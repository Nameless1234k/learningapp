import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/api_endpoints.dart';
import '../../utils/url_helper.dart';
import '../models/admin_user_model.dart';
import '../models/admin_subject_model.dart';
import '../models/admin_lesson_model.dart';
import '../models/admin_exam_model.dart';

class AdminApiService {
  static const Duration _timeout = Duration(seconds: 15);
  static const Duration _uploadTimeout = Duration(seconds: 60);

  dynamic _decodeOrThrow(http.Response response, String fallbackMessage) {
    final bodyStr = utf8.decode(response.bodyBytes);
    dynamic decoded;
    if (bodyStr.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(bodyStr);
      } catch (_) {}
    }

    if (response.statusCode == 200) {
      return decoded;
    }

    final message = (decoded is Map && decoded['message'] != null)
        ? decoded['message'].toString()
        : (bodyStr.trim().isNotEmpty && decoded == null ? bodyStr.trim() : fallbackMessage);
    throw Exception(message);
  }

  // =========================================================================
  // 1. QUẢN LÝ TÀI KHOẢN (USER MANAGEMENT)
  // =========================================================================

  Future<List<AdminUserModel>> getUsers({String? keyword}) async {
    final uri = Uri.parse(ApiEndpoints.adminUsersAPI).replace(
      queryParameters: (keyword != null && keyword.trim().isNotEmpty)
          ? {'keyword': keyword.trim()}
          : null,
    );

    final response = await http.get(uri).timeout(_timeout);
    final List data = _decodeOrThrow(response, 'Không thể tải danh sách tài khoản') as List;
    return data.map((e) => AdminUserModel.fromJson(e)).toList();
  }

  Future<AdminUserModel> updateUserStatus(String id, bool isActive) async {
    final response = await http
        .put(
          Uri.parse('${ApiEndpoints.adminUsersAPI}/$id/status'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'isActive': isActive}),
        )
        .timeout(_timeout);
    return AdminUserModel.fromJson(_decodeOrThrow(response, 'Lỗi cập nhật trạng thái'));
  }

  Future<void> bulkUpdateStatus(List<String> ids, bool isActive) async {
    final response = await http
        .put(
          Uri.parse(ApiEndpoints.adminUsersBulkStatusAPI),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'ids': ids, 'isActive': isActive}),
        )
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi cập nhật trạng thái hàng loạt');
  }

  Future<void> deleteUser(String id) async {
    final response = await http.delete(Uri.parse('${ApiEndpoints.adminUsersAPI}/$id')).timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi xóa tài khoản');
  }

  Future<void> bulkDeleteUsers(List<String> ids) async {
    final response = await http
        .post(
          Uri.parse(ApiEndpoints.adminUsersBulkDeleteAPI),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'ids': ids}),
        )
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi xóa nhiều tài khoản');
  }

  Future<List<Map<String, String>>> getNotificationTypes() async {
    try {
      final response = await http.get(Uri.parse(ApiEndpoints.adminNotificationTypesAPI)).timeout(_timeout);
      if (response.statusCode == 200) {
        final List<dynamic> data = _decodeOrThrow(response, 'Lỗi tải loại thông báo') as List<dynamic>;
        return data.map((e) => {
          'value': e['value'].toString(),
          'label': e['label'].toString(),
        }).toList();
      }
    } catch (_) {}

    // Fallback chuẩn theo ràng buộc CHECK trong database (chk_notifications_type)
    return const [
      {'value': 'system', 'label': 'Hệ thống (system)'},
      {'value': 'reminder', 'label': 'Nhắc nhở học tập (reminder)'},
      {'value': 'other', 'label': 'Khác (other)'},
    ];
  }

  Future<int> sendNotification({
    required List<String> userIds,
    required String type,
    required String title,
    String? body,
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiEndpoints.adminNotificationsSendAPI),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userIds': userIds,
            'type': type,
            'title': title,
            'body': body,
          }),
        )
        .timeout(_timeout);
    final data = _decodeOrThrow(response, 'Lỗi gửi thông báo');
    return (data['count'] as num?)?.toInt() ?? userIds.length;
  }

  // =========================================================================
  // 2. QUẢN LÝ MÔN HỌC (SUBJECT MANAGEMENT)
  // =========================================================================

  Future<List<AdminSubjectModel>> getSubjects({String? keyword}) async {
    final uri = Uri.parse(ApiEndpoints.adminSubjectsAPI).replace(
      queryParameters: (keyword != null && keyword.trim().isNotEmpty)
          ? {'keyword': keyword.trim()}
          : null,
    );

    final response = await http.get(uri).timeout(_timeout);
    final List data = _decodeOrThrow(response, 'Không thể tải danh sách môn học') as List;
    return data.map((e) => AdminSubjectModel.fromJson(e)).toList();
  }

  Future<AdminSubjectModel> createSubject(String code, String name, int displayOrder) async {
    final response = await http
        .post(
          Uri.parse(ApiEndpoints.adminSubjectsAPI),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'code': code.trim(),
            'name': name.trim(),
            'displayOrder': displayOrder,
          }),
        )
        .timeout(_timeout);

    return AdminSubjectModel.fromJson(_decodeOrThrow(response, 'Lỗi thêm môn học'));
  }

  Future<AdminSubjectModel> updateSubject(String id, String code, String name, int displayOrder) async {
    final response = await http
        .put(
          Uri.parse('${ApiEndpoints.adminSubjectsAPI}/$id'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'code': code.trim(),
            'name': name.trim(),
            'displayOrder': displayOrder,
          }),
        )
        .timeout(_timeout);

    return AdminSubjectModel.fromJson(_decodeOrThrow(response, 'Lỗi cập nhật môn học'));
  }

  Future<void> deleteSubject(String id) async {
    final response = await http.delete(Uri.parse('${ApiEndpoints.adminSubjectsAPI}/$id')).timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi xóa môn học');
  }

  // =========================================================================
  // 3. QUẢN TRỊ BÀI HỌC & TÀI LIỆU PDF (LESSON & DOCUMENT MANAGEMENT)
  // =========================================================================

  Future<List<AdminLessonModel>> getLessons({String? subjectId, String? keyword}) async {
    final queryParams = <String, String>{};
    if (subjectId != null && subjectId.trim().isNotEmpty) {
      queryParams['subjectId'] = subjectId.trim();
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['keyword'] = keyword.trim();
    }

    final uri = Uri.parse(ApiEndpoints.adminLessonsAPI).replace(
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );

    final response = await http.get(uri).timeout(_timeout);
    final List data = _decodeOrThrow(response, 'Không thể tải danh sách bài học') as List;
    return data.map((e) => AdminLessonModel.fromJson(e)).toList();
  }

  Future<AdminLessonModel> createLesson({
    required String title,
    required String subjectId,
    required int lessonNo,
    List<int>? fileBytes,
    String? fileName,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(ApiEndpoints.adminLessonsAPI));
    request.fields['title'] = title.trim();
    request.fields['subjectId'] = subjectId.trim();
    request.fields['lessonNo'] = lessonNo.toString();

    if (fileBytes != null && fileName != null) {
      request.files.add(
        http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
      );
    }

    final streamedResponse = await request.send().timeout(_uploadTimeout);
    final response = await http.Response.fromStream(streamedResponse).timeout(_uploadTimeout);
    return AdminLessonModel.fromJson(_decodeOrThrow(response, 'Lỗi thêm bài học'));
  }

  Future<AdminLessonModel> updateLesson({
    required String id,
    String? title,
    String? subjectId,
    int? lessonNo,
    List<int>? fileBytes,
    String? fileName,
    bool removeFile = false,
  }) async {
    final request = http.MultipartRequest('PUT', Uri.parse('${ApiEndpoints.adminLessonsAPI}/$id'));
    if (title != null) request.fields['title'] = title.trim();
    if (subjectId != null) request.fields['subjectId'] = subjectId.trim();
    if (lessonNo != null) request.fields['lessonNo'] = lessonNo.toString();
    if (removeFile) {
      request.fields['removeFile'] = 'true';
    } else if (fileBytes != null && fileName != null) {
      request.files.add(
        http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
      );
    }

    final streamedResponse = await request.send().timeout(_uploadTimeout);
    final response = await http.Response.fromStream(streamedResponse).timeout(_uploadTimeout);
    return AdminLessonModel.fromJson(_decodeOrThrow(response, 'Lỗi cập nhật bài học'));
  }

  Future<void> deleteLesson(String id) async {
    final response = await http.delete(Uri.parse('${ApiEndpoints.adminLessonsAPI}/$id')).timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi xóa bài học');
  }

  // =========================================================================
  // 4. QUẢN TRỊ ĐỀ THI (EXAM MANAGEMENT)
  // =========================================================================

  Future<List<AdminExamModel>> getExams({String? subjectId, String? keyword}) async {
    final queryParams = <String, String>{};
    if (subjectId != null && subjectId.isNotEmpty) {
      queryParams['subjectId'] = subjectId;
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['keyword'] = keyword.trim();
    }

    final uri = Uri.parse(ApiEndpoints.adminExamsAPI).replace(
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );

    final response = await http.get(uri).timeout(_timeout);
    final List data = _decodeOrThrow(response, 'Không thể tải danh sách đề thi') as List;
    return data.map((e) => AdminExamModel.fromJson(e)).toList();
  }

  Future<AdminExamDetailModel> getExamDetail(String id) async {
    final response = await http.get(Uri.parse('${ApiEndpoints.adminExamsAPI}/$id')).timeout(_timeout);
    return AdminExamDetailModel.fromJson(_decodeOrThrow(response, 'Không thể tải thông tin đề thi'));
  }

  Future<AdminExamDetailModel> createExam({
    required String title,
    required String subjectId,
    required int timeLimit,
    required List<QuestionModel> questions,
  }) async {
    final body = jsonEncode({
      'title': title,
      'subjectId': subjectId,
      'timeLimit': timeLimit,
      'questions': questions.map((q) => q.toJson()).toList(),
    });

    final response = await http
        .post(
          Uri.parse(ApiEndpoints.adminExamsAPI),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: body,
        )
        .timeout(_timeout);

    return AdminExamDetailModel.fromJson(_decodeOrThrow(response, 'Lỗi khi tạo đề thi'));
  }

  Future<AdminExamDetailModel> updateExam({
    required String id,
    required String title,
    required String subjectId,
    required int timeLimit,
    required List<QuestionModel> questions,
  }) async {
    final body = jsonEncode({
      'title': title,
      'subjectId': subjectId,
      'timeLimit': timeLimit,
      'questions': questions.map((q) => q.toJson()).toList(),
    });

    final response = await http
        .put(
          Uri.parse('${ApiEndpoints.adminExamsAPI}/$id'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: body,
        )
        .timeout(_timeout);

    return AdminExamDetailModel.fromJson(_decodeOrThrow(response, 'Lỗi khi cập nhật đề thi'));
  }

  Future<void> deleteExam(String id) async {
    final response = await http.delete(Uri.parse('${ApiEndpoints.adminExamsAPI}/$id')).timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi khi xóa đề thi');
  }

  Future<void> bulkDeleteExams(List<String> ids) async {
    final response = await http
        .post(
          Uri.parse(ApiEndpoints.adminExamsBulkDeleteAPI),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({'ids': ids}),
        )
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi khi xóa đề thi hàng loạt');
  }

  // =========================================================================
  // 5. TIỆN ÍCH PHÂN GIẢI URL TÀI LIỆU (DOCUMENT URL RESOLUTION)
  // =========================================================================

  String getDocumentFileUrl({String? documentId, String? filePath}) {
    if (documentId != null && documentId.isNotEmpty) {
      return '${ApiEndpoints.documentsAPI}/$documentId/file';
    }
    if (filePath != null && filePath.isNotEmpty) {
      return UrlHelper.getFullPdfUrl(filePath);
    }
    return '';
  }
}
