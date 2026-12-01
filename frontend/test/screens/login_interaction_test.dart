import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:learningapp/admin/screens/admin_login_screen.dart';
import 'package:learningapp/controllers/login_controller.dart';
import 'package:learningapp/screens/change_password_screen.dart';
import 'package:learningapp/screens/login_screen.dart';
import 'package:learningapp/services/auth_service.dart';

void main() {
  group('LoginScreen & CustomTextField Input / Error Resilience Tests', () {
    testWidgets('Chuyển focus giữa Email và Mật khẩu + bật/tắt con mắt không làm đơ hoặc mất focus', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      final emailField = find.byType(TextField).at(0);
      final passwordField = find.byType(TextField).at(1);

      // 1. Nhập email
      await tester.tap(emailField);
      await tester.pump();
      await tester.enterText(emailField, 'user@gmail.com');
      await tester.pump();

      // 2. Chạm vào vùng rìa trái của ô Mật khẩu (gần icon khóa) để kiểm tra không bị unfocus ngược
      final passwordLeftEdge = tester.getRect(passwordField).centerLeft + const Offset(12, 0);
      await tester.tapAt(passwordLeftEdge);
      await tester.pump();

      final passwordEditable = tester.widget<EditableText>(
        find.descendant(of: passwordField, matching: find.byType(EditableText)),
      );
      expect(passwordEditable.focusNode.hasFocus, isTrue);

      await tester.enterText(passwordField, '123456');
      await tester.pump();
      expect(passwordEditable.controller.text, '123456');

      // 3. Bấm icon con mắt hiện/ẩn mật khẩu vẫn sửa được tiếp
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      await tester.enterText(passwordField, '12345678');
      await tester.pump();
      expect(passwordEditable.controller.text, '12345678');
    });

    testWidgets('Sai mật khẩu trả về POST 400: tắt loading, hiện lỗi tiếng Việt chuẩn và vẫn gõ lại mật khẩu bình thường', (tester) async {
      final mockClient = MockClient((request) async {
        final bodyBytes = utf8.encode(
          jsonEncode({
            'success': false,
            'message': 'Tài khoản hoặc mật khẩu không chính xác!',
          }),
        );
        return http.Response.bytes(
          bodyBytes,
          400,
          headers: {'content-type': 'application/json'},
        );
      });

      final controller = LoginController(authService: AuthService(client: mockClient));

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(loginController: controller),
        ),
      );

      final emailField = find.byType(TextField).at(0);
      final passwordField = find.byType(TextField).at(1);

      await tester.enterText(emailField, 'user@gmail.com');
      await tester.enterText(passwordField, 'wrong_password');
      await tester.pump();

      // Bấm nút Đăng nhập ngay
      await tester.ensureVisible(find.text('Đăng nhập ngay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng nhập ngay'));
      await tester.pumpAndSettle();

      // Nút không bị đơ loading, lỗi hiển thị qua SnackBar cũ đúng 1 lần
      expect(find.text('Đăng nhập ngay'), findsOneWidget);
      expect(find.text('Tài khoản hoặc mật khẩu không chính xác!'), findsOneWidget);

      // Ô mật khẩu vẫn bấm vào và sửa lại bình thường sau khi gặp 400
      await tester.tap(passwordField);
      await tester.pump();
      await tester.enterText(passwordField, 'new_password');
      await tester.pump();

      final passwordEditable = tester.widget<EditableText>(
        find.descendant(of: passwordField, matching: find.byType(EditableText)),
      );
      expect(passwordEditable.controller.text, 'new_password');
    });

    testWidgets('POST 400 với body rỗng không làm treo loading ở LoginScreen', (tester) async {
      final mockClient = MockClient((request) async {
        return http.Response('', 400);
      });

      final controller = LoginController(authService: AuthService(client: mockClient));

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(loginController: controller),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'user@gmail.com');
      await tester.enterText(find.byType(TextField).at(1), 'wrong_password');
      await tester.ensureVisible(find.text('Đăng nhập ngay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng nhập ngay'));
      await tester.pumpAndSettle();

      expect(find.text('Đăng nhập ngay'), findsOneWidget);
      expect(find.text('Đăng nhập thất bại'), findsAtLeastNWidgets(1));
    });

    testWidgets('Sau POST 400: bật/tắt con mắt, đổi focus qua lại Email/Password vẫn gõ và xóa được bình thường', (tester) async {
      final mockClient = MockClient((request) async {
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'success': false,
            'message': 'Tài khoản hoặc mật khẩu không chính xác!',
          })),
          400,
          headers: {'content-type': 'application/json'},
        );
      });

      final controller = LoginController(authService: AuthService(client: mockClient));

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(loginController: controller),
        ),
      );

      final emailField = find.byType(TextField).at(0);
      final passwordField = find.byType(TextField).at(1);

      // Tắt autofillHints để tránh lỗi EngineAutofillForm trên Flutter Web khi toggle obscureText
      expect(tester.widget<TextField>(emailField).autofillHints, isNull);
      expect(tester.widget<TextField>(passwordField).autofillHints, isNull);

      await tester.enterText(emailField, 'user@gmail.com');
      await tester.enterText(passwordField, 'wrong123');
      await tester.ensureVisible(find.text('Đăng nhập ngay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng nhập ngay'));
      await tester.pumpAndSettle();

      // 1. Sửa ở chế độ ẩn mật khẩu sau 400
      await tester.tap(passwordField);
      await tester.pump();
      await tester.enterText(passwordField, 'wrong124');
      await tester.pump();

      // 2. Bấm con mắt sang chế độ hiện mật khẩu + sửa text
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(tester.widget<TextField>(passwordField).obscureText, isFalse);

      await tester.enterText(passwordField, 'wrong125');
      await tester.pump();

      // 3. Chuyển focus sang Email rồi bấm con mắt, quay lại Password vẫn focus và sửa được
      await tester.tap(emailField);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();
      expect(tester.widget<TextField>(passwordField).obscureText, isTrue);

      await tester.tap(passwordField);
      await tester.pump();
      final passwordEditable = tester.widget<EditableText>(
        find.descendant(of: passwordField, matching: find.byType(EditableText)),
      );
      expect(passwordEditable.focusNode.hasFocus, isTrue);

      await tester.enterText(passwordField, 'fixed_pass');
      await tester.pump();
      expect(passwordEditable.controller.text, 'fixed_pass');
    });

    testWidgets('ChangePasswordScreen và AdminLoginScreen tắt autofillHints và giữ cấu hình chống đơ con mắt trên Web', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ChangePasswordScreen()),
      );
      final changePassFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(changePassFields.length, 3);
      for (final tf in changePassFields) {
        expect(tf.autofillHints, isNull);
        expect(tf.enableSuggestions, isFalse);
        expect(tf.autocorrect, isFalse);
      }

      await tester.pumpWidget(
        const MaterialApp(home: AdminLoginScreen()),
      );
      final adminPassTextField = tester.widget<TextField>(find.byType(TextField).at(1));
      expect(adminPassTextField.autofillHints, isNull);
      expect(adminPassTextField.enableSuggestions, isFalse);
      expect(adminPassTextField.autocorrect, isFalse);
    });
  });
}
