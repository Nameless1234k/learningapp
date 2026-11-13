import 'package:flutter/material.dart';
import '../widgets/app_refresh_indicator.dart';
import '../widgets/notification_bell_icon.dart';

// =========================================================================================
// [TÊN FILE: search_screen.dart]
// [VỊ TRÍ]: lib/screens/search_screen.dart
// [MỤC ĐÍCH]: Màn hình trắng (Placeholder) cho tính năng "Tra cứu" (Tab 2 ở Bottom Bar).
// Theo yêu cầu của dự án: tạo trang trắng giữ chỗ trước để chuyển tab không bị lỗi.
// =========================================================================================

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Column(
          children: [
            // 1. THANH TIÊU ĐỀ ĐỒNG BỘ CHUẨN CÁC TAB
            Padding(
              padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 16.0, bottom: 8.0),
              child: SizedBox(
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
                          'Tra cứu',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B),
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Khái niệm và tài liệu học tập',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF8E8E93),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const NotificationBellIcon(size: 42),
                  ],
                ),
              ),
            ),

            // 2. PHẦN NỘI DUNG CUỘN & LÀM MỚI
            Expanded(
              child: AppRefreshIndicator(
                onRefresh: () async {
                  await Future.delayed(const Duration(milliseconds: 300));
                },
                child: SingleChildScrollView(
                  physics: AppRefreshIndicator.alwaysScrollPhysics,
                  child: Container(
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height * 0.75,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon minh họa cho tính năng tìm kiếm
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF334155).withValues(alpha: 0.5)
                        : const Color(0xFF15193B).withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.search_rounded,
                    size: 64,
                    color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Tính năng Tra cứu',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Hệ thống đang phát triển tính năng tra cứu khái niệm và kiến thức lý luận chính trị.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? const Color(0xFF94A3B8) : Colors.black54,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    ],
    ),
    ),
    );
  }
}
