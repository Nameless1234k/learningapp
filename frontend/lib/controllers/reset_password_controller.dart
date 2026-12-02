import '../services/auth_service.dart';
import '../utils/app_validator.dart';

class ResetPasswordController {
  final AuthService _authService = AuthService();

  Future<String?> resetPassword(
    String email,
    String password,
    String confirmPassword,
  ) async {
    if (password.isEmpty || confirmPassword.isEmpty) {
      return "Vui lòng nhập đầy đủ thông tin";
    }

    if (password.length < 8) {
      return "Mật khẩu phải dài ít nhất 8 ký tự";
    }

    if (password != confirmPassword) {
      return "Mật khẩu không khớp";
    }

    try {
      await _authService.resetPassword(email, password);
      return null;
    } catch (e) {
      return AppValidator.formatException(e);
    }
  }
}
