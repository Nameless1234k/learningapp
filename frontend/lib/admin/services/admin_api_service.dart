import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/api_endpoints.dart';
import '../../services/user_session.dart';
import '../../utils/url_helper.dart';
import '../models/admin_document_model.dart';
import '../models/admin_user_model.dart';
import '../models/admin_subject_model.dart';
import '../models/admin_lesson_model.dart';
import '../models/admin_exam_model.dart';
import '../models/system_log_model.dart';

class AdminApiService {
  static const Duration _timeout = Duration(seconds: 15);
  static const Duration _uploadTimeout = Duration(seconds: 60);

  Map<String, String> _headers({bool json = false}) {
    final headers = <String, String>{};
    if (json) {
      headers['Content-Type'] = 'application/json; charset=UTF-8';
    }
    final token = UserSession.currentToken;
    if (token != null && token.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${token.trim()}';
    }
    return headers;
  }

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

    if (response.statusCode == 401) {
      UserSession.clear();
      final msg = (decoded is Map && decoded['message'] != null)
          ? decoded['message'].toString()
          : 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại!';
      throw Exception(msg);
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

    final response = await http.get(uri, headers: _headers()).timeout(_timeout);
    final List data = _decodeOrThrow(response, 'Không thể tải danh sách tài khoản') as List;
    return data.map((e) => AdminUserModel.fromJson(e)).toList();
  }

  Future<AdminUserModel> createUser({
    required String firstName,
    required String lastName,
    required String email,
    String? phone,
    required String password,
    required String confirmPassword,
    required String role,
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiEndpoints.adminUsersAPI),
          headers: _headers(json: true),
          body: jsonEncode({
            'firstName': firstName.trim(),
            'lastName': lastName.trim(),
            'email': email.trim(),
            'phone': phone?.trim(),
            'password': password,
            'confirmPassword': confirmPassword,
            'role': role.trim().toUpperCase(),
          }),
        )
        .timeout(_timeout);
    return AdminUserModel.fromJson(_decodeOrThrow(response, 'Lỗi tạo tài khoản mới'));
  }

  Future<AdminUserModel> updateUserRole(String id, String role) async {
    final response = await http
        .put(
          Uri.parse('${ApiEndpoints.adminUsersAPI}/$id/role'),
          headers: _headers(json: true),
          body: jsonEncode({'role': role.trim().toUpperCase()}),
        )
        .timeout(_timeout);
    return AdminUserModel.fromJson(_decodeOrThrow(response, 'Lỗi cập nhật vai trò tài khoản'));
  }

  Future<AdminUserModel> updateUserStatus(String id, bool isActive) async {
    final response = await http
        .put(
          Uri.parse('${ApiEndpoints.adminUsersAPI}/$id/status'),
          headers: _headers(json: true),
          body: jsonEncode({'isActive': isActive}),
        )
        .timeout(_timeout);
    return AdminUserModel.fromJson(_decodeOrThrow(response, 'Lỗi cập nhật trạng thái'));
  }

  Future<void> bulkUpdateStatus(List<String> ids, bool isActive) async {
    final response = await http
        .put(
          Uri.parse(ApiEndpoints.adminUsersBulkStatusAPI),
          headers: _headers(json: true),
          body: jsonEncode({'ids': ids, 'isActive': isActive}),
        )
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi cập nhật trạng thái hàng loạt');
  }

  Future<void> deleteUser(String id) async {
    final response = await http
        .delete(Uri.parse('${ApiEndpoints.adminUsersAPI}/$id'), headers: _headers())
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi xóa tài khoản');
  }

  Future<void> bulkDeleteUsers(List<String> ids) async {
    final response = await http
        .post(
          Uri.parse(ApiEndpoints.adminUsersBulkDeleteAPI),
          headers: _headers(json: true),
          body: jsonEncode({'ids': ids}),
        )
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi xóa nhiều tài khoản');
  }

  Future<List<Map<String, String>>> getNotificationTypes() async {
    try {
      final response = await http
          .get(Uri.parse(ApiEndpoints.adminNotificationTypesAPI), headers: _headers())
          .timeout(_timeout);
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
          headers: _headers(json: true),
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

    final response = await http.get(uri, headers: _headers()).timeout(_timeout);
    final List data = _decodeOrThrow(response, 'Không thể tải danh sách môn học') as List;
    return data.map((e) => AdminSubjectModel.fromJson(e)).toList();
  }

  Future<AdminSubjectModel> createSubject(String code, String name, int displayOrder) async {
    final response = await http
        .post(
          Uri.parse(ApiEndpoints.adminSubjectsAPI),
          headers: _headers(json: true),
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
          headers: _headers(json: true),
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
    final response = await http
        .delete(Uri.parse('${ApiEndpoints.adminSubjectsAPI}/$id'), headers: _headers())
        .timeout(_timeout);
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

    final response = await http.get(uri, headers: _headers()).timeout(_timeout);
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
    request.headers.addAll(_headers());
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
    request.headers.addAll(_headers());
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

  Future<AdminLessonModel> attachLessonDocument(String lessonId, String? documentId) async {
    final response = await http
        .put(
          Uri.parse('${ApiEndpoints.adminLessonsAPI}/$lessonId/document'),
          headers: _headers(json: true),
          body: jsonEncode({'documentId': documentId}),
        )
        .timeout(_timeout);
    return AdminLessonModel.fromJson(_decodeOrThrow(response, 'Lỗi gắn tài liệu cho bài học'));
  }

  Future<void> deleteLesson(String id) async {
    final response = await http
        .delete(Uri.parse('${ApiEndpoints.adminLessonsAPI}/$id'), headers: _headers())
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi xóa bài học');
  }

  Future<List<AdminDocumentModel>> getDocuments({String? subjectId, String? keyword}) async {
    final queryParams = <String, String>{};
    if (subjectId != null && subjectId.trim().isNotEmpty) {
      queryParams['subjectId'] = subjectId.trim();
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['keyword'] = keyword.trim();
    }

    final uri = Uri.parse(ApiEndpoints.adminDocumentsAPI).replace(
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );

    final response = await http.get(uri, headers: _headers()).timeout(_timeout);
    final List data = _decodeOrThrow(response, 'Không thể tải danh sách tài liệu') as List;
    return data.map((e) => AdminDocumentModel.fromJson(e)).toList();
  }

  Future<AdminDocumentModel> createDocument({
    required String subjectId,
    required List<int> fileBytes,
    required String fileName,
    String? customFileName,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(ApiEndpoints.adminDocumentsAPI));
    request.headers.addAll(_headers());
    request.fields['subjectId'] = subjectId.trim();
    if (customFileName != null && customFileName.trim().isNotEmpty) {
      request.fields['fileName'] = customFileName.trim();
    }
    request.files.add(
      http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
    );

    final streamedResponse = await request.send().timeout(_uploadTimeout);
    final response = await http.Response.fromStream(streamedResponse).timeout(_uploadTimeout);
    return AdminDocumentModel.fromJson(_decodeOrThrow(response, 'Lỗi tải lên tài liệu'));
  }

  Future<AdminDocumentModel> updateDocument({
    required String id,
    String? subjectId,
    String? customFileName,
    List<int>? fileBytes,
    String? fileName,
  }) async {
    final request = http.MultipartRequest('PUT', Uri.parse('${ApiEndpoints.adminDocumentsAPI}/$id'));
    request.headers.addAll(_headers());
    if (subjectId != null) request.fields['subjectId'] = subjectId.trim();
    if (customFileName != null && customFileName.trim().isNotEmpty) {
      request.fields['fileName'] = customFileName.trim();
    }
    if (fileBytes != null && fileName != null) {
      request.files.add(
        http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
      );
    }

    final streamedResponse = await request.send().timeout(_uploadTimeout);
    final response = await http.Response.fromStream(streamedResponse).timeout(_uploadTimeout);
    return AdminDocumentModel.fromJson(_decodeOrThrow(response, 'Lỗi cập nhật tài liệu'));
  }

  Future<void> deleteDocument(String id) async {
    final response = await http
        .delete(Uri.parse('${ApiEndpoints.adminDocumentsAPI}/$id'), headers: _headers())
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi xóa tài liệu');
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

    final response = await http.get(uri, headers: _headers()).timeout(_timeout);
    final List data = _decodeOrThrow(response, 'Không thể tải danh sách đề thi') as List;
    return data.map((e) => AdminExamModel.fromJson(e)).toList();
  }

  Future<AdminExamDetailModel> getExamDetail(String id) async {
    final response = await http
        .get(Uri.parse('${ApiEndpoints.adminExamsAPI}/$id'), headers: _headers())
        .timeout(_timeout);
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
          headers: _headers(json: true),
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
          headers: _headers(json: true),
          body: body,
        )
        .timeout(_timeout);

    return AdminExamDetailModel.fromJson(_decodeOrThrow(response, 'Lỗi khi cập nhật đề thi'));
  }

  Future<void> deleteExam(String id) async {
    final response = await http
        .delete(Uri.parse('${ApiEndpoints.adminExamsAPI}/$id'), headers: _headers())
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi khi xóa đề thi');
  }

  Future<void> bulkDeleteExams(List<String> ids) async {
    final response = await http
        .post(
          Uri.parse(ApiEndpoints.adminExamsBulkDeleteAPI),
          headers: _headers(json: true),
          body: jsonEncode({'ids': ids}),
        )
        .timeout(_timeout);
    _decodeOrThrow(response, 'Lỗi khi xóa đề thi hàng loạt');
  }

  // =========================================================================
  // 5. LỊCH SỬ HỆ THỐNG (SYSTEM AUDIT LOGS)
  // =========================================================================

  Future<SystemLogPageModel> getSystemLogs({
    String? keyword,
    String? module,
    String? action,
    String? actorRole,
    String? status,
    String? fromDate,
    String? toDate,
    int page = 0,
    int size = 20,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'size': size.toString(),
    };
    if (keyword != null && keyword.trim().isNotEmpty) queryParams['keyword'] = keyword.trim();
    if (module != null && module != 'ALL' && module.trim().isNotEmpty) queryParams['module'] = module.trim();
    if (action != null && action != 'ALL' && action.trim().isNotEmpty) queryParams['action'] = action.trim();
    if (actorRole != null && actorRole != 'ALL' && actorRole.trim().isNotEmpty) queryParams['actorRole'] = actorRole.trim();
    if (status != null && status != 'ALL' && status.trim().isNotEmpty) queryParams['status'] = status.trim();
    if (fromDate != null && fromDate.trim().isNotEmpty) queryParams['fromDate'] = fromDate.trim();
    if (toDate != null && toDate.trim().isNotEmpty) queryParams['toDate'] = toDate.trim();

    final uri = Uri.parse(ApiEndpoints.adminSystemLogsAPI).replace(queryParameters: queryParams);
    final response = await http.get(uri, headers: _headers()).timeout(_timeout);
    final data = _decodeOrThrow(response, 'Không thể tải lịch sử hệ thống') as Map<String, dynamic>;
    return SystemLogPageModel.fromJson(data);
  }

  Future<SystemLogFiltersModel> getSystemLogFilters() async {
    try {
      final response = await http
          .get(Uri.parse(ApiEndpoints.adminSystemLogFiltersAPI), headers: _headers())
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final data = _decodeOrThrow(response, 'Lỗi tải bộ lọc lịch sử') as Map<String, dynamic>;
        return SystemLogFiltersModel.fromJson(data);
      }
    } catch (_) {}
    return SystemLogFiltersModel.defaults();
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
