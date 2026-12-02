import '../services/auth_service.dart';
import '../services/theme_service.dart';
import '../services/user_session.dart';
import '../utils/app_validator.dart';

// [TÊN FILE: login_controller.dart]
// [VỊ TRÍ]: lib/controllers/login_controller.dart
// [KẾT NỐI]: Màn hình Login (Screen) sẽ gọi hàm login() ở đây. File này lại giao tiếp tiếp với AuthService.
// [MỤC ĐÍCH]: File này CHỈ CHỨA LOGIC XỬ LÝ (kiểm tra đầu vào, gọi mạng, trả về kết quả). 
// Hoàn toàn không dính dáng đến UI (không BuildContext, không báo lỗi SnackBar, không chuyển trang).

class LoginController {
  final AuthService _authService;

  LoginController({AuthService? authService}) : _authService = authService ?? AuthService();

  // Hàm trả về String nếu gặp lỗi. Trả về null nếu thành công.
  Future<String?> login({required String email, required String password}) async {
    // 1. Kiểm tra dữ liệu (Validation)
    if (email.isEmpty || password.isEmpty) {
      return "Vui lòng nhập đầy đủ thông tin";
    }

    // 2. Logic gọi API
    try {
      final authData = await _authService.login(email, password);
      final userId = authData['userId']?.toString() ?? '';
      // Tự động lưu thông tin phiên làm việc bền vững vào UserSession (LocalStorage)
      await UserSession.saveSession(
        userId: userId,
        token: authData['token']?.toString() ?? '',
        email: authData['email']?.toString() ?? email,
        fullName: authData['fullName']?.toString() ?? '',
        role: authData['role']?.toString().toUpperCase() ?? 'USER',
      );

      // Tự động nạp cấu hình Dark Mode của riêng người dùng này khi đăng nhập
      if (userId.isNotEmpty) {
        await ThemeService.loadUserSettings(userId);
      }
      // Nếu không văng lỗi (catch) nghĩa là API chạy thành công
      return null;
      
    } catch (e) {
      // 3. Logic xử lý lỗi thông qua AppValidator dùng chung
      return AppValidator.formatException(e);
    }
  }
}

