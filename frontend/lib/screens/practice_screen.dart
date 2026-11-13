import 'package:flutter/material.dart';
import '../widgets/app_refresh_indicator.dart';
import '../widgets/notification_bell_icon.dart';

// =========================================================================================
// [TÊN FILE: practice_screen.dart]
// [VỊ TRÍ]: lib/screens/practice_screen.dart
// [MỤC ĐÍCH]: Màn hình trắng (Placeholder) cho tính năng "Luyện tập" (Tab 4 ở Bottom Bar).
// Dùng làm trang giữ chỗ cho các bài trắc nghiệm, giải thích (Screen 15).
// =========================================================================================

class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});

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
                          'Luyện tập',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B),
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Trắc nghiệm và ôn luyện kiến thức',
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
                // Icon minh họa cho tính năng làm bài tập, thi thử
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF334155).withValues(alpha: 0.5)
                        : const Color(0xFF15193B).withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.checklist_rounded,
                    size: 64,
                    color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Luyện tập trắc nghiệm',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tính năng luyện tập trắc nghiệm có lời giải thích chi tiết đang được hoàn thiện.',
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
