import '../../services/auth_service.dart';
import '../../services/user_session.dart';

class AdminAuthController {
  final AuthService _authService = AuthService();

  Future<String?> login({required String email, required String password}) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      return 'Vui lòng nhập đầy đủ Email và Mật khẩu!';
    }

    try {
      final authData = await _authService.login(email.trim(), password.trim());

      final role = authData['role']?.toString().trim().toUpperCase() ?? 'USER';
      if (role != 'ADMIN' && role != 'LECTURER') {
        await UserSession.clear();
        return 'Tài khoản của bạn không có quyền truy cập hệ thống Quản trị / Giảng viên!';
      }

      // Lưu phiên làm việc bền vững kèm đúng vai trò (ADMIN hoặc LECTURER)
      await UserSession.saveSession(
        userId: authData['userId']?.toString() ?? '',
        token: authData['token']?.toString() ?? '',
        email: authData['email']?.toString() ?? email.trim(),
        fullName: authData['fullName']?.toString() ?? (role == 'ADMIN' ? 'Quản trị viên' : 'Giảng viên'),
        role: role,
      );

      return null; // Đăng nhập thành công
    } catch (e) {
      String rawError = e.toString();
      if (rawError.startsWith("Exception: ")) {
        return rawError.replaceAll("Exception: ", "");
      }
      return rawError;
    }
  }
}
