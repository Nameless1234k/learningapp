import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_endpoints.dart';

class AuthService {
  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 15);

  AuthService({http.Client? client}) : _client = client ?? http.Client();

  Map<String, dynamic> _decodeResponseMap(http.Response response) {
    if (response.bodyBytes.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return <String, dynamic>{};
  }

  String _extractErrorMessage(http.Response response, String fallback) {
    final map = _decodeResponseMap(response);
    final msg = map['message']?.toString().trim();
    if (msg != null && msg.isNotEmpty) return msg;
    return fallback;
  }

  // Thực hiện gọi API đăng nhập. Hàm sẽ gửi email và password lên server.
  // Trả về một đối tượng chứa token và thông tin user nếu thành công.
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _client
        .post(
          Uri.parse(ApiEndpoints.loginAPI),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return _decodeResponseMap(response);
    }
    throw Exception(_extractErrorMessage(response, 'Đăng nhập thất bại'));
  }

  // Thực hiện đăng ký tài khoản mới.
  Future<Map<String, dynamic>> register(
      String firstName, String lastName, String email, String? phone, String password) async {
    final response = await _client
        .post(
          Uri.parse(ApiEndpoints.registerAPI),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({
            'firstName': firstName,
            'lastName': lastName,
            'email': email,
            'phone': phone,
            'password': password,
          }),
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return _decodeResponseMap(response);
    }
    throw Exception(_extractErrorMessage(response, 'Đăng ký thất bại'));
  }

  // Gửi yêu cầu quên mật khẩu, API sẽ trả về thông báo gửi OTP.
  Future<void> forgotPassword(String email) async {
    final response = await _client
        .post(
          Uri.parse(ApiEndpoints.forgotPasswordAPI),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({'email': email}),
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response, 'Lỗi gửi yêu cầu'));
    }
  }

  // Gửi mã OTP lên server để xác thực
  Future<void> verifyOtp(String email, String otp) async {
    final response = await _client
        .post(
          Uri.parse(ApiEndpoints.verifyOtpAPI),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({'email': email, 'otp': otp}),
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response, 'Mã OTP không hợp lệ'));
    }
  }

  // Cập nhật mật khẩu mới
  Future<void> resetPassword(String email, String newPassword) async {
    final response = await _client
        .post(
          Uri.parse(ApiEndpoints.resetPasswordAPI),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({'email': email, 'newPassword': newPassword}),
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response, 'Lỗi đổi mật khẩu'));
    }
  }
}
