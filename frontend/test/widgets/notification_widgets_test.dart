import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/controllers/notification_controller.dart';
import 'package:learningapp/models/notification_model.dart';
import 'package:learningapp/services/notification_service.dart';
import 'package:learningapp/services/user_session.dart';
import 'package:learningapp/widgets/notification_bell_icon.dart';
import 'package:learningapp/screens/search_screen.dart';
import 'package:learningapp/screens/practice_screen.dart';
import 'package:learningapp/screens/document_list_screen.dart';
import 'package:learningapp/screens/profile_screen.dart';

class FakeNotificationService extends NotificationService {
  List<NotificationModel> notifications = [];
  int unreadCount = 0;
  bool markReadCalled = false;

  @override
  Future<List<NotificationModel>> getNotifications(String userId, {int limit = 30}) async {
    return notifications;
  }

  @override
  Future<Map<String, dynamic>> getUnreadCount(String userId) async {
    return {
      'unreadCount': unreadCount,
      'hasUnread': unreadCount > 0,
    };
  }

  @override
  Future<bool> markAllAsRead(String userId) async {
    markReadCalled = true;
    unreadCount = 0;
    return true;
  }
}

void main() {
  group('Notification Widgets Tests', () {
    late FakeNotificationService fakeService;
    late NotificationController testController;

    setUp(() {
      UserSession.currentUserId = 'test-user';
      fakeService = FakeNotificationService();
      testController = NotificationController(service: fakeService);
    });

    tearDown(() {
      testController.stopPolling();
      UserSession.currentUserId = null;
    });

    testWidgets('TC-WIDGET-NOTIF-01: Chuông hiển thị chấm vàng khi có thông báo chưa đọc', (WidgetTester tester) async {
      fakeService.unreadCount = 1;
      await testController.checkUnread(userId: 'test-user');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: NotificationBellIcon(
                controller: testController,
                size: 44,
                enablePolling: false,
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      // Kiểm tra icon chuông xuất hiện
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

      // Kiểm tra chấm vàng xuất hiện (Container màu 0xFFF59E0B)
      final yellowDotFinder = find.byWidgetPredicate((widget) {
        if (widget is Container && widget.decoration is BoxDecoration) {
          final box = widget.decoration as BoxDecoration;
          return box.color == const Color(0xFFF59E0B);
        }
        return false;
      });
      expect(yellowDotFinder, findsOneWidget);
    });

    testWidgets('TC-WIDGET-NOTIF-02: Chuông không hiển thị chấm vàng khi không có thông báo chưa đọc', (WidgetTester tester) async {
      fakeService.unreadCount = 0;
      await testController.checkUnread(userId: 'test-user');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: NotificationBellIcon(
                controller: testController,
                size: 44,
                enablePolling: false,
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      final yellowDotFinder = find.byWidgetPredicate((widget) {
        if (widget is Container && widget.decoration is BoxDecoration) {
          final box = widget.decoration as BoxDecoration;
          return box.color == const Color(0xFFF59E0B);
        }
        return false;
      });
      expect(yellowDotFinder, findsNothing);
    });

    testWidgets('TC-WIDGET-NOTIF-03: Nhấn chuông mở BottomSheet hiển thị tiêu đề và danh sách thông báo', (WidgetTester tester) async {
      final now = DateTime.now();
      fakeService.unreadCount = 2;
      fakeService.notifications = [
        NotificationModel(
          id: 'n1',
          userId: 'test-user',
          type: 'reminder',
          title: 'Bạn có bài tập Triết học mới',
          body: 'Hãy làm bài trắc nghiệm chương 1',
          isRead: false,
          createdAt: now.subtract(const Duration(minutes: 5)),
        ),
        NotificationModel(
          id: 'n2',
          userId: 'test-user',
          type: 'system',
          title: 'Cập nhật tài liệu mới',
          body: null,
          isRead: false,
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: NotificationBellIcon(
                controller: testController,
                size: 44,
                enablePolling: false,
              ),
            ),
          ),
        ),
      );

      // Nhấn vào chiếc chuông
      await tester.tap(find.byType(NotificationBellIcon));
      await tester.pumpAndSettle();

      // Kiểm tra Header "Thông báo" và nút đóng
      expect(find.text('Thông báo'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      // Kiểm tra các item thông báo
      expect(find.text('Bạn có bài tập Triết học mới'), findsOneWidget);
      expect(find.text('5 phút trước'), findsOneWidget);
      expect(find.text('Cập nhật tài liệu mới'), findsOneWidget);
      expect(find.text('2 giờ trước'), findsOneWidget);

      // Đóng bottom sheet bằng cách nhấn nút 'X'
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Thông báo'), findsNothing);
    });

    testWidgets('TC-WIDGET-NOTIF-04: Đồng bộ kích thước size 42 của NotificationBellIcon trên cả 5 màn hình', (WidgetTester tester) async {
      // 1. Kiểm tra hằng số kích thước chuẩn
      expect(NotificationBellIcon.defaultSize, equals(42.0));

      // 2. SearchScreen
      await tester.pumpWidget(const MaterialApp(home: SearchScreen()));
      final searchBell = tester.widget<NotificationBellIcon>(find.byType(NotificationBellIcon));
      expect(searchBell.size, equals(42.0));

      // 3. PracticeScreen
      await tester.pumpWidget(const MaterialApp(home: PracticeScreen()));
      final practiceBell = tester.widget<NotificationBellIcon>(find.byType(NotificationBellIcon));
      expect(practiceBell.size, equals(42.0));

      // 4. DocumentListScreen
      await tester.pumpWidget(const MaterialApp(home: DocumentListScreen()));
      final docBell = tester.widget<NotificationBellIcon>(find.byType(NotificationBellIcon));
      expect(docBell.size, equals(42.0));

      // 5. ProfileScreen
      await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
      final profileBell = tester.widget<NotificationBellIcon>(find.byType(NotificationBellIcon));
      expect(profileBell.size, equals(42.0));
    });
  });
}
