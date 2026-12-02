import 'package:flutter/material.dart';
import '../controllers/notification_controller.dart';
import '../models/notification_model.dart';

// =========================================================================================
// [TÊN FILE: notification_bottom_sheet.dart]
// [VỊ TRÍ]: lib/widgets/notification_bottom_sheet.dart
// [TẦNG KIẾN TRÚC]: View / Reusable Component (Mô hình MVC)
// [MỤC ĐÍCH]: Hiển thị Modal Bottom Sheet danh sách thông báo người dùng theo đúng thiết kế
// Adobe XD (screen_5, screen_7, screen_10). Hỗ trợ Dark Mode và trạng thái trống (empty state).
// =========================================================================================

class NotificationBottomSheet extends StatelessWidget {
  final NotificationController controller;

  const NotificationBottomSheet({
    super.key,
    required this.controller,
  });

  /// Hàm tiện ích mở Bottom Sheet thông báo từ bất kỳ màn hình nào
  static Future<void> show(BuildContext context, {NotificationController? controller, String? userId}) {
    final effectiveController = controller ?? NotificationController.instance;

    // Kích hoạt nạp thông báo và ghi nhận mốc thời gian ngay khi bấm chuông
    effectiveController.openNotifications(userId: userId);

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AnimatedBuilder(
        animation: effectiveController,
        builder: (context, _) => NotificationBottomSheet(controller: effectiveController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final primaryTextColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B);
    final secondaryTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final dividerColor = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    final closeBtnBg = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

    final screenHeight = MediaQuery.of(context).size.height;
    final maxHeight = screenHeight * 0.70;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. THANH TIÊU ĐỀ: "Thông báo" + Nút đóng X bo tròn (Theo Adobe XD)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Thông báo',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                    letterSpacing: -0.3,
                  ),
                ),
                // Nút đóng 'X' hình tròn
                Material(
                  color: closeBtnBg,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).pop(),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: secondaryTextColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 4),

          // 2. PHẦN THÂN: Trạng thái đang tải, Lỗi, Trống hoặc Danh sách thông báo
          Flexible(
            child: _buildBody(context, isDark, primaryTextColor, secondaryTextColor, dividerColor),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool isDark,
    Color primaryTextColor,
    Color secondaryTextColor,
    Color dividerColor,
  ) {
    if (controller.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (controller.errorMessage != null && controller.notifications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 48, color: Colors.red.shade400),
              const SizedBox(height: 12),
              Text(
                controller.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: secondaryTextColor, fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => controller.refreshNotifications(),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (controller.notifications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF334155).withValues(alpha: 0.4)
                      : const Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: 44,
                  color: secondaryTextColor,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Chưa có thông báo nào',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: primaryTextColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Các thông báo bài học và cập nhật mới sẽ hiển thị tại đây.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Danh sách thông báo theo đúng thiết kế Adobe XD
    return RefreshIndicator(
      onRefresh: () => controller.refreshNotifications(),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        itemCount: controller.notifications.length,
        separatorBuilder: (context, index) => Divider(
          height: 24,
          thickness: 0.8,
          color: dividerColor,
        ),
        itemBuilder: (context, index) {
          final item = controller.notifications[index];
          return _buildNotificationItem(item, isDark, primaryTextColor, secondaryTextColor);
        },
      ),
    );
  }

  Widget _buildNotificationItem(
    NotificationModel item,
    bool isDark,
    Color primaryTextColor,
    Color secondaryTextColor,
  ) {
    final bulletColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Chấm tròn bullet bên trái (Đặc trưng thiết kế Adobe XD)
        Container(
          margin: const EdgeInsets.only(top: 6, right: 14),
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: bulletColor,
            shape: BoxShape.circle,
          ),
        ),

        // Tiêu đề và khoảng thời gian bên dưới
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: primaryTextColor,
                  height: 1.35,
                ),
              ),
              if (item.body != null && item.body!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.body!,
                  style: TextStyle(
                    fontSize: 13,
                    color: secondaryTextColor,
                    height: 1.3,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              // Khoảng thời gian: tính toán đồng bộ theo mốc controller.lastSnapshotTime
              Text(
                item.getRelativeTime(relativeTo: controller.lastSnapshotTime),
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
