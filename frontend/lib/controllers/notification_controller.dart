import 'dart:async';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../services/user_session.dart';

// =========================================================================================
// [TÊN FILE: notification_controller.dart]
// [VỊ TRÍ]: lib/controllers/notification_controller.dart
// [TẦNG KIẾN TRÚC]: Controller (Mô hình MVC - Quản lý trạng thái)
// [MỤC ĐÍCH]:
// - Quản lý trạng thái thông báo: danh sách thông báo, số lượng chưa đọc, cờ chấm vàng (hasUnread).
// - Quản lý mốc thời gian xem (lastSnapshotTime): chỉ tính lại khoảng thời gian khi người dùng nhấn chuông.
// - Cung cấp thể hiện dùng chung (instance) để đồng bộ trạng thái chuông thông báo trên cả 5 Tab.
// =========================================================================================

class NotificationController extends ChangeNotifier {
  static NotificationController? _instance;

  /// Thể hiện dùng chung duy nhất (Singleton) giữa cả 5 tab
  static NotificationController get instance {
    _instance ??= NotificationController();
    return _instance!;
  }

  /// Cho phép đặt lại thể hiện (phục vụ Unit Test)
  static void setMockInstance(NotificationController? mockInstance) {
    _instance = mockInstance;
  }

  final NotificationService _service;

  NotificationController({NotificationService? service})
      : _service = service ?? NotificationService();

  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasUnread = false;
  int _unreadCount = 0;
  DateTime? _lastSnapshotTime;
  Timer? _pollingTimer;
  final Set<Object> _pollingOwners = {};

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasUnread => _hasUnread;
  int get unreadCount => _unreadCount;
  DateTime? get lastSnapshotTime => _lastSnapshotTime;

  /// Bắt đầu lắng nghe tự động (Polling định kỳ) để tự động phát hiện khi CSDL có thông báo mới
  void startPolling({String? userId, Duration interval = const Duration(seconds: 30), Object? owner}) {
    if (owner != null) {
      _pollingOwners.add(owner);
      if (_pollingTimer?.isActive ?? false) return;
    }
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(interval, (_) {
      checkUnread(userId: userId);
    });
  }

  /// Dừng lắng nghe tự động (chỉ hủy timer khi không còn widget nào đăng ký polling)
  void stopPolling({Object? owner}) {
    if (owner != null) {
      _pollingOwners.remove(owner);
      if (_pollingOwners.isNotEmpty) return;
    } else {
      _pollingOwners.clear();
    }
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  /// Kiểm tra số lượng thông báo chưa đọc từ server để bật/tắt chấm vàng trên chuông.
  Future<void> checkUnread({String? userId}) async {
    final effectiveUserId = userId ?? UserSession.currentUserId;
    if (effectiveUserId == null || effectiveUserId.isEmpty) {
      if (_hasUnread || _unreadCount != 0) {
        _hasUnread = false;
        _unreadCount = 0;
        notifyListeners();
      }
      return;
    }

    try {
      final res = await _service.getUnreadCount(effectiveUserId);
      final newCount = res['unreadCount'] as int? ?? 0;
      final newHasUnread = res['hasUnread'] as bool? ?? (newCount > 0);

      // Chỉ cập nhật và thông báo UI khi có sự thay đổi dữ liệu thực sự
      if (_unreadCount != newCount || _hasUnread != newHasUnread) {
        _unreadCount = newCount;
        _hasUnread = newHasUnread;
        notifyListeners();
      }
    } catch (_) {
      // Khi mất mạng hoặc lỗi, giữ nguyên trạng thái an toàn
    }
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }

  /// Kích hoạt khi người dùng nhấn vào chuông thông báo:
  /// 1. Ghi nhận thời điểm hiện tại (_lastSnapshotTime) để tính toán đồng loạt "khoảng thời gian trước".
  /// 2. Tải danh sách thông báo mới nhất.
  /// 3. Đánh dấu tất cả thông báo là đã đọc (tắt chấm vàng).
  Future<void> openNotifications({String? userId, int limit = 30}) async {
    final effectiveUserId = userId ?? UserSession.currentUserId;
    
    // Ghi nhận thời điểm bấm chuông làm mốc tính thời gian cho tất cả thông báo
    _lastSnapshotTime = DateTime.now();

    if (effectiveUserId == null || effectiveUserId.isEmpty) {
      _errorMessage = 'Chưa xác định người dùng.';
      _notifications = [];
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final list = await _service.getNotifications(effectiveUserId, limit: limit);
      _notifications = list;
      _errorMessage = null;

      // Đánh dấu tất cả đã đọc trên server và giao diện
      if (_hasUnread || _unreadCount > 0) {
        await _service.markAllAsRead(effectiveUserId);
        _hasUnread = false;
        _unreadCount = 0;
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tải lại thông báo khi đang mở BottomSheet (kéo vuốt làm mới)
  Future<void> refreshNotifications({String? userId}) async {
    await openNotifications(userId: userId);
  }
}
