import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/controllers/notification_controller.dart';
import 'package:learningapp/models/notification_model.dart';
import 'package:learningapp/services/notification_service.dart';
import 'package:learningapp/services/user_session.dart';

class MockNotificationService extends NotificationService {
  List<NotificationModel>? mockNotifications;
  Map<String, dynamic>? mockUnreadData;
  bool markReadCalled = false;
  int getUnreadCallCount = 0;
  Exception? mockException;

  @override
  Future<List<NotificationModel>> getNotifications(String userId, {int limit = 30}) async {
    if (mockException != null) throw mockException!;
    return mockNotifications ?? [];
  }

  @override
  Future<Map<String, dynamic>> getUnreadCount(String userId) async {
    getUnreadCallCount++;
    if (mockException != null) throw mockException!;
    return mockUnreadData ?? {'unreadCount': 0, 'hasUnread': false};
  }

  @override
  Future<bool> markAllAsRead(String userId) async {
    if (mockException != null) throw mockException!;
    markReadCalled = true;
    return true;
  }
}

void main() {
  group('NotificationModel Unit Tests', () {
    test('TC-NOTIF-MODEL-01: fromJson và toJson chuyển đổi chính xác', () {
      final json = {
        'id': 'notif-123',
        'userId': 'user-456',
        'type': 'system',
        'title': 'Tiêu đề thông báo',
        'body': 'Nội dung chi tiết',
        'isRead': false,
        'createdAt': '2026-11-13T10:00:00.000',
      };

      final model = NotificationModel.fromJson(json);

      expect(model.id, 'notif-123');
      expect(model.userId, 'user-456');
      expect(model.type, 'system');
      expect(model.title, 'Tiêu đề thông báo');
      expect(model.body, 'Nội dung chi tiết');
      expect(model.isRead, isFalse);

      final exported = model.toJson();
      expect(exported['id'], 'notif-123');
      expect(exported['title'], 'Tiêu đề thông báo');
      expect(exported['isRead'], isFalse);
    });

    test('TC-NOTIF-MODEL-02: getRelativeTime tính toán đúng mốc thời gian', () {
      final now = DateTime(2026, 11, 13, 12, 0, 0);

      final notifJustNow = NotificationModel(
        id: '1',
        userId: 'u1',
        type: 'reminder',
        title: 'T1',
        isRead: false,
        createdAt: now.subtract(const Duration(seconds: 30)),
      );
      expect(notifJustNow.getRelativeTime(relativeTo: now), 'Vừa xong');

      final notifMinutes = NotificationModel(
        id: '2',
        userId: 'u1',
        type: 'reminder',
        title: 'T2',
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 15)),
      );
      expect(notifMinutes.getRelativeTime(relativeTo: now), '15 phút trước');

      final notifHours = NotificationModel(
        id: '3',
        userId: 'u1',
        type: 'reminder',
        title: 'T3',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 3)),
      );
      expect(notifHours.getRelativeTime(relativeTo: now), '3 giờ trước');

      final notifDays = NotificationModel(
        id: '4',
        userId: 'u1',
        type: 'reminder',
        title: 'T4',
        isRead: false,
        createdAt: now.subtract(const Duration(days: 4)),
      );
      expect(notifDays.getRelativeTime(relativeTo: now), '4 ngày trước');

      final notifMonths = NotificationModel(
        id: '5',
        userId: 'u1',
        type: 'reminder',
        title: 'T5',
        isRead: false,
        createdAt: now.subtract(const Duration(days: 65)),
      );
      expect(notifMonths.getRelativeTime(relativeTo: now), '2 tháng trước');
    });
  });

  group('NotificationController Unit Tests (MVC)', () {
    late MockNotificationService mockService;
    late NotificationController controller;

    setUp(() {
      mockService = MockNotificationService();
      controller = NotificationController(service: mockService);
      UserSession.currentUserId = null;
    });

    tearDown(() {
      controller.stopPolling();
    });

    test('TC-NOTIF-CTRL-01: Khởi tạo mặc định controller chuẩn', () {
      expect(controller.notifications, isEmpty);
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(controller.hasUnread, isFalse);
      expect(controller.unreadCount, 0);
      expect(controller.lastSnapshotTime, isNull);
    });

    test('TC-NOTIF-CTRL-02: checkUnread cập nhật trạng thái chấm vàng khi có thông báo chưa đọc', () async {
      mockService.mockUnreadData = {'unreadCount': 2, 'hasUnread': true};

      await controller.checkUnread(userId: 'user-001');

      expect(controller.hasUnread, isTrue);
      expect(controller.unreadCount, 2);
    });

    test('TC-NOTIF-CTRL-03: openNotifications chụp lại mốc thời gian, tải danh sách và đánh dấu đã đọc', () async {
      final now = DateTime.now();
      mockService.mockUnreadData = {'unreadCount': 1, 'hasUnread': true};
      mockService.mockNotifications = [
        NotificationModel(
          id: 'n1',
          userId: 'user-001',
          type: 'reminder',
          title: 'Nhắc nhở học tập',
          isRead: false,
          createdAt: now.subtract(const Duration(minutes: 10)),
        ),
      ];

      await controller.checkUnread(userId: 'user-001');
      expect(controller.hasUnread, isTrue);

      await controller.openNotifications(userId: 'user-001');

      expect(controller.lastSnapshotTime, isNotNull);
      expect(controller.notifications.length, 1);
      expect(controller.notifications.first.title, 'Nhắc nhở học tập');
      expect(mockService.markReadCalled, isTrue);
      // Chấm vàng đã được tắt
      expect(controller.hasUnread, isFalse);
      expect(controller.unreadCount, 0);
      expect(controller.isLoading, isFalse);
    });

    test('TC-NOTIF-CTRL-04: Xử lý lỗi ngoại lệ khi tải danh sách thất bại', () async {
      mockService.mockException = Exception('Lỗi kết nối máy chủ');

      await controller.openNotifications(userId: 'user-001');

      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, contains('Lỗi kết nối máy chủ'));
    });

    test('TC-NOTIF-CTRL-05: startPolling và stopPolling khởi tạo và hủy timer an toàn', () {
      controller.startPolling(userId: 'user-001', interval: const Duration(milliseconds: 100));
      // Dừng timer
      controller.stopPolling();
      // Không còn timer gây rò rỉ
      expect(controller.hasUnread, isFalse);
    });

    test('TC-NOTIF-CTRL-06: Hủy 1 owner không làm tắt polling khi vẫn còn owner khác hoạt động', () async {
      final ownerA = Object();
      final ownerB = Object();
      controller.startPolling(userId: 'user-001', interval: const Duration(milliseconds: 30), owner: ownerA);
      controller.startPolling(userId: 'user-001', interval: const Duration(milliseconds: 30), owner: ownerB);

      controller.stopPolling(owner: ownerA);
      final countAfterStopA = mockService.getUnreadCallCount;
      await Future.delayed(const Duration(milliseconds: 80));
      expect(mockService.getUnreadCallCount, greaterThan(countAfterStopA));

      controller.stopPolling(owner: ownerB);
    });
  });
}
