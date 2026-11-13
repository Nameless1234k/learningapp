import '../services/auth_service.dart';
import '../utils/app_validator.dart';

class ForgotPasswordController {
  final AuthService _authService = AuthService();

  Future<String?> sendOtp(String email) async {
    if (email.isEmpty) {
      return "Vui lòng nhập email";
    }

    try {
      await _authService.forgotPassword(email);
      return null;
    } catch (e) {
      return AppValidator.formatException(e);
    }
  }
}
