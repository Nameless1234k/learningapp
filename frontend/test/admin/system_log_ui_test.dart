import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/admin/controllers/admin_system_log_controller.dart';
import 'package:learningapp/admin/models/system_log_model.dart';
import 'package:learningapp/admin/screens/admin_layout.dart';
import 'package:learningapp/admin/screens/admin_system_log_screen.dart';
import 'package:learningapp/admin/services/admin_api_service.dart';

class _FakeLogApiService extends AdminApiService {
  final Map<int, SystemLogPageModel> pages;

  _FakeLogApiService(this.pages);

  @override
  Future<SystemLogFiltersModel> getSystemLogFilters() async =>
      SystemLogFiltersModel.defaults();

  @override
  Future<SystemLogPageModel> getSystemLogs({
    String? keyword,
    String? module,
    String? action,
    String? actorRole,
    String? status,
    String? fromDate,
    String? toDate,
    int page = 0,
    int size = 20,
  }) async {
    return pages[page] ??
        SystemLogPageModel(
          items: const [],
          page: page,
          size: size,
          totalElements: 0,
          totalPages: 0,
        );
  }
}

void main() {
  group('System Log Models, Controller & UI Tests', () {
    test('TC-SYSLOG-01: Parse SystemLogPageModel và SystemLogFiltersModel từ JSON', () {
      final page = SystemLogPageModel.fromJson({
        'items': [
          {
            'id': 'log-1',
            'actorId': 'u-1',
            'actorEmail': 'gv@gmail.com',
            'actorName': 'Nguyen Minh',
            'actorRole': 'LECTURER',
            'module': 'SUBJECT',
            'action': 'CREATE',
            'targetType': 'SUBJECT',
            'targetId': 'sub-1',
            'targetLabel': 'TH - Triết học',
            'description': 'Thêm môn học mới: Triết học (TH)',
            'metadata': '{"code":"TH"}',
            'ipAddress': '127.0.0.1',
            'status': 'SUCCESS',
            'createdAt': '2026-12-16 12:00:00',
          }
        ],
        'page': 0,
        'size': 20,
        'totalElements': 25,
        'totalPages': 2,
      });

      expect(page.items.length, 1);
      expect(page.items.first.actorRole, 'LECTURER');
      expect(page.items.first.module, 'SUBJECT');
      expect(page.totalElements, 25);
      expect(page.totalPages, 2);

      final filters = SystemLogFiltersModel.fromJson({
        'modules': [
          {'value': 'ALL', 'label': 'Tất cả phân hệ'},
          {'value': 'SUBJECT', 'label': 'Môn học (SUBJECT)'},
        ],
        'actions': [],
        'roles': [],
        'statuses': [],
      });
      expect(filters.modules.length, 2);
      expect(filters.modules[1].value, 'SUBJECT');
    });

    test('TC-SYSLOG-02: AdminSystemLogController quản lý cuộn tải thêm (loadMore) và resetFilters', () async {
      final api = _FakeLogApiService({
        0: SystemLogPageModel(
          items: [
            SystemLogModel(
              id: 'l1',
              actorEmail: 'admin@gmail.com',
              actorName: 'Admin',
              actorRole: 'ADMIN',
              module: 'USER',
              action: 'CREATE',
              description: 'Tạo Giảng viên',
              status: 'SUCCESS',
              createdAt: '2026-12-16 12:00:00',
            ),
          ],
          page: 0,
          size: 30,
          totalElements: 2,
          totalPages: 2,
        ),
        1: SystemLogPageModel(
          items: [
            SystemLogModel(
              id: 'l2',
              actorEmail: 'gv@gmail.com',
              actorName: 'Giảng viên',
              actorRole: 'LECTURER',
              module: 'SUBJECT',
              action: 'CREATE',
              description: 'Thêm môn học',
              status: 'SUCCESS',
              createdAt: '2026-12-16 11:00:00',
            ),
          ],
          page: 1,
          size: 30,
          totalElements: 2,
          totalPages: 2,
        ),
      });

      final controller = AdminSystemLogController(apiService: api);
      expect(controller.selectedModule, 'ALL');
      expect(controller.hasMore, isFalse);

      await controller.loadInitial();
      expect(controller.logs.map((e) => e.id), ['l1']);
      expect(controller.hasMore, isTrue);

      await controller.loadMore();
      expect(controller.logs.map((e) => e.id), ['l1', 'l2']);
      expect(controller.hasMore, isFalse);

      controller.resetFilters(reload: false);
      expect(controller.selectedModule, 'ALL');
      expect(controller.selectedAction, 'ALL');
      expect(controller.selectedRole, 'ALL');
      expect(controller.selectedStatus, 'ALL');
      expect(controller.page, 0);
    });

    testWidgets('TC-SYSLOG-03: AdminSystemLogScreen hiển thị danh sách log, dialog chi tiết và không tràn ở mọi màn hình', (tester) async {
      final controller = AdminSystemLogController();
      controller.setLogsForTest(
        items: [
          SystemLogModel(
            id: 'log-1',
            actorEmail: 'gv@gmail.com',
            actorName: 'Giang Vien A',
            actorRole: 'LECTURER',
            module: 'LESSON',
            action: 'CREATE',
            targetLabel: 'Bài 1: Khái luận',
            description: 'Thêm bài học "Bài 1: Khái luận" thuộc môn Triết học',
            metadata: '{"lessonNo":1}',
            ipAddress: '192.168.1.10',
            status: 'SUCCESS',
            createdAt: '2026-12-16 12:30:00',
          ),
          SystemLogModel(
            id: 'log-2',
            actorEmail: 'bad@gmail.com',
            actorName: 'Hoc Vien B',
            actorRole: 'USER',
            module: 'AUTH',
            action: 'LOGIN',
            description: 'Đăng nhập thất bại do sai mật khẩu: bad@gmail.com',
            status: 'FAILED',
            createdAt: '2026-12-16 12:25:00',
          ),
        ],
        page: 0,
        totalElements: 2,
        totalPages: 1,
      );

      // Màn rộng 1920x1080
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminSystemLogScreen(controller: controller, autoLoad: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Lịch sử hệ thống'), findsOneWidget);
      expect(find.text('2 bản ghi'), findsOneWidget);
      expect(find.text('Thành công'), findsOneWidget);
      expect(find.text('Thất bại'), findsOneWidget);
      expect(find.text('Trang 1 / 1'), findsNothing);
      expect(find.text('Trước'), findsNothing);
      expect(find.text('Sau'), findsNothing);

      // Nhấn vào dòng log đầu tiên -> mở Dialog chi tiết
      await tester.tap(find.text('Thêm bài học "Bài 1: Khái luận" thuộc môn Triết học'));
      await tester.pumpAndSettle();

      expect(find.text('Chi tiết nhật ký hệ thống'), findsOneWidget);
      expect(find.text('192.168.1.10'), findsOneWidget);
      expect(find.text('{"lessonNo":1}'), findsOneWidget);

      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết nhật ký hệ thống'), findsNothing);

      // Kiểm tra màn hình hẹp 640x720 không tràn
      await tester.binding.setSurfaceSize(const Size(640, 720));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminSystemLogScreen(controller: controller, autoLoad: false),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('TC-SYSLOG-04: AdminLayout chuyển sang tab Lịch sử hệ thống hiển thị AdminSystemLogScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1366, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: AdminLayout()));
      await tester.pump();

      await tester.tap(find.text('Lịch sử hệ thống'));
      await tester.pumpAndSettle();

      expect(find.byType(AdminSystemLogScreen), findsOneWidget);
      expect(find.text('Theo dõi hoạt động đăng nhập, quản lý tài khoản và học liệu toàn hệ thống'), findsOneWidget);
    });
  });
}
