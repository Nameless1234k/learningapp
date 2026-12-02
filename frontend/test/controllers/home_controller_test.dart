import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/controllers/home_controller.dart';
import 'package:learningapp/models/home_dashboard_model.dart';
import 'package:learningapp/services/home_service.dart';
import 'package:learningapp/services/user_session.dart';

class MockHomeService extends HomeService {
  HomeDashboardModel? mockResult;
  Exception? mockException;

  @override
  Future<HomeDashboardModel> getDashboard(String userId) async {
    if (mockException != null) {
      throw mockException!;
    }
    return mockResult ??
        HomeDashboardModel(
          greeting: 'Xin chào, Test!',
          userFullName: 'Nguyễn Văn Test',
          userInitials: 'NT',
          isNewUser: false,
          todaySession: null,
          recentLessons: [],
        );
  }
}

void main() {
  group('HomeController Unit Tests (MVC)', () {
    late MockHomeService mockService;
    late HomeController controller;

    setUp(() {
      mockService = MockHomeService();
      controller = HomeController(homeService: mockService);
      UserSession.currentUserId = null;
    });

    test('TC-HOME-CTRL-01: Khởi tạo mặc định chuẩn', () {
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(controller.dashboard, isNull);
    });

    test('TC-HOME-CTRL-02: Báo lỗi khi không có userId và UserSession rỗng', () async {
      await controller.loadDashboard();

      expect(controller.dashboard, isNull);
      expect(controller.errorMessage, 'Chưa xác định được phiên làm việc của người dùng.');
    });

    test('TC-HOME-CTRL-03: Nạp dashboard thành công khi có userId', () async {
      final mockData = HomeDashboardModel(
        greeting: 'Chào mừng bạn đến với Learning App',
        userFullName: 'Lê Anh Huy',
        userInitials: 'LH',
        isNewUser: true,
        todaySession: TodaySessionModel(
          lessonId: 'less_1',
          subjectId: 'sub_1',
          subjectName: 'Triết học',
          lessonNo: 1,
          lessonTitle: 'Bài 1: Khái luận',
          progressPercent: 0.0,
          lastPosition: 1,
          totalPages: 15,
          buttonText: 'Vào học',
          status: 'NOT_STARTED',
        ),
        recentLessons: [],
      );
      mockService.mockResult = mockData;

      await controller.loadDashboard(userId: 'test_user_id');

      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(controller.dashboard, isNotNull);
      expect(controller.dashboard?.userFullName, 'Lê Anh Huy');
      expect(controller.dashboard?.isNewUser, isTrue);
      expect(controller.dashboard?.todaySession?.buttonText, 'Vào học');
    });

    test('TC-HOME-CTRL-04: Xử lý ngoại lệ từ Service và lưu errorMessage', () async {
      mockService.mockException = Exception('Không thể kết nối đến máy chủ');

      await controller.loadDashboard(userId: 'test_user_id');

      expect(controller.isLoading, isFalse);
      expect(controller.dashboard, isNull);
      expect(controller.errorMessage, 'Không thể kết nối đến máy chủ');
    });

    test('TC-HOME-CTRL-05: isRefresh = true không kích hoạt isLoading ban đầu', () async {
      bool capturedLoading = false;
      controller.addListener(() {
        if (controller.isLoading) {
          capturedLoading = true;
        }
      });

      await controller.loadDashboard(userId: 'test_user_id', isRefresh: true);

      expect(capturedLoading, isFalse);
    });
  });
}
