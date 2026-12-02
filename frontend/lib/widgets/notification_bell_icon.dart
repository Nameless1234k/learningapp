import 'package:flutter/material.dart';
import '../controllers/notification_controller.dart';
import 'notification_bottom_sheet.dart';

// =========================================================================================
// [TÊN FILE: notification_bell_icon.dart]
// [VỊ TRÍ]: lib/widgets/notification_bell_icon.dart
// [TẦNG KIẾN TRÚC]: View / Reusable Component (Mô hình MVC)
// [MỤC ĐÍCH]:
// - Widget biểu tượng chuông thông báo tái sử dụng cho toàn bộ 5 Tab.
// - Tự động hiển thị chấm tròn màu vàng ở góc trên bên phải khi có thông báo chưa đọc trong CSDL.
// - Khi người dùng bấm vào chuông: Gọi Controller tải thông báo, tính khoảng thời gian và mở Bottom Sheet.
// =========================================================================================

class NotificationBellIcon extends StatefulWidget {
  /// Kích thước tiêu chuẩn của biểu tượng chuông (đồng bộ 100% trên cả 5 Tab)
  static const double defaultSize = 42.0;

  final NotificationController? controller;
  final String? userId;
  final double size;
  final bool enablePolling;

  const NotificationBellIcon({
    super.key,
    this.controller,
    this.userId,
    this.size = defaultSize,
    this.enablePolling = true,
  });

  @override
  State<NotificationBellIcon> createState() => _NotificationBellIconState();
}

class _NotificationBellIconState extends State<NotificationBellIcon> with WidgetsBindingObserver {
  late final NotificationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? NotificationController.instance;
    WidgetsBinding.instance.addObserver(this);

    // 1. Kiểm tra ngay lập tức khi widget xuất hiện
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.checkUnread(userId: widget.userId);
    });

    // 2. Tự động kiểm tra định kỳ để phát hiện ngay khi thêm dữ liệu từ Database
    if (widget.enablePolling) {
      _controller.startPolling(userId: widget.userId, interval: const Duration(seconds: 30), owner: this);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.enablePolling) {
      if (state == AppLifecycleState.resumed) {
        // Khi người dùng chuyển từ ứng dụng khác quay lại màn hình app -> Kiểm tra ngay tức thì
        _controller.checkUnread(userId: widget.userId);
        _controller.startPolling(userId: widget.userId, interval: const Duration(seconds: 30), owner: this);
      } else if (state == AppLifecycleState.paused) {
        _controller.stopPolling(owner: this);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.enablePolling) {
      _controller.stopPolling(owner: this);
    }
    super.dispose();
  }

  void _onTap() {
    NotificationBottomSheet.show(context, controller: _controller, userId: widget.userId);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    // Viền tròn bên ngoài rõ nét hơn (Slate 300 / Slate 600, độ dày 1.4)
    final borderColor = isDark ? const Color(0xFF475569) : const Color(0xFFD1D5DB);
    final iconColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B);
    final iconSize = widget.size * 0.54;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final hasUnread = _controller.hasUnread;

        return Tooltip(
          message: 'Thông báo',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _onTap,
              borderRadius: BorderRadius.circular(widget.size / 2),
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: containerBg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: borderColor,
                    width: 1.4,
                  ),
                ),
                child: Center(
                  child: SizedBox(
                    width: iconSize,
                    height: iconSize,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Icon chiếc chuông màu xanh đậm
                        Icon(
                          Icons.notifications_none_rounded,
                          color: iconColor,
                          size: iconSize,
                        ),

                        // Dấu chấm vàng nằm ở góc trên bên phải, đè trực tiếp lên đường viền chuông màu xanh đậm
                        if (hasUnread)
                          Positioned(
                            top: 1.5,
                            right: 3.0,
                            child: Container(
                              width: 10.5,
                              height: 10.5,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B), // Màu vàng cam Amber nổi bật
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: containerBg,
                                  width: 2.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                                    blurRadius: 3,
                                    spreadRadius: 0.5,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
