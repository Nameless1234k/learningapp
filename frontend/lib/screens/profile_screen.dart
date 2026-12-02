import 'package:flutter/material.dart';
import '../controllers/profile_controller.dart';
import '../models/user_profile_model.dart';
import '../services/theme_service.dart';
import '../services/user_session.dart';
import '../widgets/app_refresh_indicator.dart';
import '../widgets/notification_bell_icon.dart';
import '../widgets/profile_score_chart.dart';
import 'login_screen.dart';
import 'profile_edit_screen.dart';

// =========================================================================================
// [TÊN FILE: profile_screen.dart]
// [VỊ TRÍ]: lib/screens/profile_screen.dart
// [MỤC ĐÍCH]: Màn hình "Cá nhân" (Tab 5 ở Bottom Bar) thiết kế chuẩn theo screen_22.png:
// - Header: Tiêu đề "Cá nhân", phụ đề "Thống kê và thiết lập", nút chuông thông báo
// - Mục Thống kê:
//   + Khi chưa có trắc nghiệm (hiện tại): Khung hiển thị "Chưa có thống kê"
//   + Kiến trúc sẵn sàng: Tự động vẽ Biểu đồ cột 5 môn (Screen 22) khi có dữ liệu
// - Mục Thiết lập:
//   + 1. Giao diện sáng/tối với Nút công tắc bật/tắt (Switch Toggle)
//   + 2. Cài đặt tài khoản cá nhân -> chuyển sang screen_24.png
//   + 3. Đăng xuất -> Dialog xác nhận và xóa phiên làm việc
// - Hỗ trợ mượt mà cả Light Mode và Dark Mode
// =========================================================================================

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen> with AutomaticKeepAliveClientMixin {
  final _profileController = ProfileController();
  UserStatisticsModel? _stats;
  bool _isLoadingStats = true;

  /// Làm mới dữ liệu thống kê điểm số (được gọi khi quay lại Tab Cá nhân hoặc sau khi làm bài)
  Future<void> refreshStatistics() => _loadStatistics();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    try {
      final stats = await _profileController.getStatistics();
      if (mounted) {
        setState(() {
          _stats = stats;
          _isLoadingStats = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingStats = false);
      }
    }
  }

  /// Xử lý đăng xuất với Dialog xác nhận
  void _handleLogout(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Xác nhận đăng xuất',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF15193B),
            ),
          ),
          content: Text(
            'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản không?',
            style: TextStyle(
              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF4B5563),
            ),
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Hủy',
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () async {
                await UserSession.clear();
                ThemeService.resetToLight(); // Trả về Light Mode khi đăng xuất, đảm bảo màn hình Login luôn ở Giao diện Sáng
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                    (route) => false,
                  );
                }
              },
              child: const Text(
                'Đăng xuất',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B);
    final secondaryTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
    final cardBorderColor = isDark ? const Color(0xFF334155) : const Color(0xFFF0E5DB);
    final cardBgColor = isDark ? const Color(0xFF1E293B) : Colors.white;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      body: SafeArea(
        child: AppRefreshIndicator(
          onRefresh: _loadStatistics,
          child: SingleChildScrollView(
            physics: AppRefreshIndicator.alwaysScrollPhysics,
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==========================================
              // 1. HEADER (Cá nhân + Thống kê và thiết lập + Nút chuông)
              // ==========================================
              SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Cá nhân',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: primaryTextColor,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Thống kê và thiết lập',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    // Nút chuông thông báo tái sử dụng có chấm vàng đồng bộ chuẩn size 42
                    const NotificationBellIcon(size: 42),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // ==========================================
              // 2. PHẦN THỐNG KÊ (Screen 22)
              // ==========================================
              Text(
                'Thống kê',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
              const SizedBox(height: 16),

              // Card hiển thị thống kê (Ponytail MVC Widget Component)
              ProfileScoreChart(isLoading: _isLoadingStats, stats: _stats),

              const SizedBox(height: 32),

              // ==========================================
              // 3. PHẦN THIẾT LẬP (Screen 22)
              // ==========================================
              Text(
                'Thiết lập',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
              const SizedBox(height: 16),

              // Khung bo viền chứa 3 mục: Sáng/Tối (Switch), Cài đặt tài khoản, Đăng xuất
              Container(
                decoration: BoxDecoration(
                  color: cardBgColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cardBorderColor, width: 1.5),
                ),
                child: Column(
                  children: [
                    // Mục 1: Giao diện sáng/tối (NÚT CÔNG TẮC BẬT TẮT SWITCH TOGGLE)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            isDark ? Icons.nightlight_round_rounded : Icons.wb_sunny_rounded,
                            size: 24,
                            color: isDark ? const Color(0xFF38BDF8) : const Color(0xFFF59E0B), // Màu cam vàng rực rỡ cho mặt trời
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Giao diện sáng/tối',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: primaryTextColor,
                              ),
                            ),
                          ),
                          Switch(
                            value: isDark,
                            activeThumbColor: const Color(0xFF38BDF8),
                            activeTrackColor: const Color(0xFF0284C7).withValues(alpha: 0.5),
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: const Color(0xFFCBD5E1),
                            onChanged: (value) {
                              ThemeService.toggleDarkMode(value);
                            },
                          ),
                        ],
                      ),
                    ),

                    Divider(height: 1, color: isDark ? const Color(0xFF334155) : const Color(0xFFF1EAE4)),

                    // Mục 2: Cài đặt tài khoản cá nhân
                    InkWell(
                      onTap: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const ProfileEditScreen()),
                        );
                        if (result == true && mounted) {
                          setState(() {}); // Làm mới lại nếu có cập nhật
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        child: Row(
                          children: [
                            Icon(
                              Icons.settings_outlined,
                              size: 24,
                              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Cài đặt tài khoản cá nhân',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: primaryTextColor,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 16,
                              color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                      ),
                    ),

                    Divider(height: 1, color: isDark ? const Color(0xFF334155) : const Color(0xFFF1EAE4)),

                    // Mục 3: Đăng xuất
                    InkWell(
                      onTap: () => _handleLogout(context, isDark),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        child: Row(
                          children: const [
                            Icon(
                              Icons.logout_rounded,
                              size: 24,
                              color: Color(0xFFC2410C),
                            ),
                            SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Đăng xuất',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFC2410C),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    ),
  );
}
}
