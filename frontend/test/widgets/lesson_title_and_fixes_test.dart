import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/controllers/home_controller.dart';
import 'package:learningapp/models/home_dashboard_model.dart';
import 'package:learningapp/screens/forgot_password_screen.dart';
import 'package:learningapp/screens/login_screen.dart';
import 'package:learningapp/screens/register_screen.dart';
import 'package:learningapp/services/home_service.dart';
import 'package:learningapp/utils/lesson_title_helper.dart';

class _DelayedHomeService extends HomeService {
  final Completer<HomeDashboardModel> completer;

  _DelayedHomeService(this.completer);

  @override
  Future<HomeDashboardModel> getDashboard(String userId) => completer.future;
}

void main() {
  group('LessonTitleHelper - Chuẩn hóa tiêu đề bài học dùng chung', () {
    test('TC-LTH-01: Không lặp tiền tố khi DB đã lưu sẵn Bài X: ...', () {
      expect(
        LessonTitleHelper.format(1, 'Bài 1: KHÁI LUẬN VỀ TRIẾT HỌC'),
        'Bài 1: KHÁI LUẬN VỀ TRIẾT HỌC',
      );
      expect(
        LessonTitleHelper.format(2, 'Bài 2. Vật chất và ý thức'),
        'Bài 2: Vật chất và ý thức',
      );
      expect(
        LessonTitleHelper.format(3, 'bài 3 - Hai nguyên lý cơ bản'),
        'Bài 3: Hai nguyên lý cơ bản',
      );
    });

    test('TC-LTH-02: Tự ghép tiền tố chuẩn khi tiêu đề chưa có Bài X và xử lý tiêu đề rỗng', () {
      expect(
        LessonTitleHelper.format(3, 'Hai nguyên lý cơ bản'),
        'Bài 3: Hai nguyên lý cơ bản',
      );
      expect(LessonTitleHelper.format(4, 'Bài 4'), 'Bài 4');
      expect(LessonTitleHelper.stripPrefix('Bài 1: Khái luận'), 'Khái luận');
    });
  });

  group('HomeController & Auth Screens Fix Verification', () {
    test('TC-HOME-DISPOSE-01: HomeController không ném lỗi khi bị dispose trước lúc API trả về', () async {
      final completer = Completer<HomeDashboardModel>();
      final controller = HomeController(homeService: _DelayedHomeService(completer));

      final future = controller.loadDashboard(userId: 'user-1');
      controller.dispose();

      completer.complete(
        HomeDashboardModel(
          greeting: 'Xin chào!',
          userFullName: 'Nguyen A',
          userInitials: 'NA',
          isNewUser: false,
          recentLessons: const [],
        ),
      );

      await expectLater(future, completes);
    });

    testWidgets('TC-AUTH-OVERFLOW-01: Login, Register & ForgotPassword không tràn màn hình hẹp 304x640 và 260x640', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final size in [const Size(304, 640), const Size(260, 640)]) {
        await tester.binding.setSurfaceSize(size);

        await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Đăng ký miễn phí'), findsOneWidget);

        await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Đăng nhập'), findsOneWidget);

        await tester.pumpWidget(const MaterialApp(home: ForgotPasswordScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Quay lại'), findsOneWidget);
      }
    });
  });
}
