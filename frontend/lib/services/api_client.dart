import 'dart:convert';
import 'package:http/http.dart' as http;
import 'user_session.dart';

// =========================================================================================
// [TÊN FILE: api_client.dart]
// [VỊ TRÍ]: lib/services/api_client.dart
// [MỤC ĐÍCH]: HTTP Client tập trung theo triết lý Ponytail:
// - Tự động thiết lập Header (Content-Type UTF-8, Authorization Bearer Token).
// - Tự động giải mã utf8.decode để hiển thị tiếng Việt chuẩn xác.
// - Tự động bắt lỗi 401 Unauthorized để xóa phiên đăng nhập (UserSession.clear).
// - Trích xuất thông báo lỗi chuẩn từ backend mà không cần lặp lại ở từng Service.
// =========================================================================================

class ApiClient {
  final http.Client _client;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> _buildHeaders([Map<String, String>? extraHeaders]) {
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      ...?extraHeaders,
    };
    if (UserSession.currentToken != null && UserSession.currentToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${UserSession.currentToken}';
    }
    return headers;
  }

  Future<dynamic> get(String url, {Map<String, String>? headers, Duration? timeout}) async {
    var req = _client.get(Uri.parse(url), headers: _buildHeaders(headers));
    final response = timeout != null ? await req.timeout(timeout) : await req;
    return _handleResponse(response);
  }

  Future<dynamic> post(String url, {Map<String, String>? headers, Object? body, Duration? timeout}) async {
    final payload = body is String ? body : (body != null ? jsonEncode(body) : null);
    var req = _client.post(Uri.parse(url), headers: _buildHeaders(headers), body: payload);
    final response = timeout != null ? await req.timeout(timeout) : await req;
    return _handleResponse(response);
  }

  Future<dynamic> put(String url, {Map<String, String>? headers, Object? body, Duration? timeout}) async {
    final payload = body is String ? body : (body != null ? jsonEncode(body) : null);
    var req = _client.put(Uri.parse(url), headers: _buildHeaders(headers), body: payload);
    final response = timeout != null ? await req.timeout(timeout) : await req;
    return _handleResponse(response);
  }

  Future<dynamic> delete(String url, {Map<String, String>? headers, Duration? timeout}) async {
    var req = _client.delete(Uri.parse(url), headers: _buildHeaders(headers));
    final response = timeout != null ? await req.timeout(timeout) : await req;
    return _handleResponse(response);
  }

  Future<dynamic> _handleResponse(http.Response response) async {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.bodyBytes.isEmpty) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    }

    if (response.statusCode == 401) {
      await UserSession.clear();
      throw Exception('Phiên đăng nhập đã hết hạn.');
    }

    String message = 'Lỗi yêu cầu máy chủ (Mã: ${response.statusCode})';
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map && decoded['message'] != null) {
        message = decoded['message'].toString();
      }
    } catch (_) {}
    throw Exception(message);
  }
}
