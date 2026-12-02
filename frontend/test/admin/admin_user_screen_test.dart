import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/admin/screens/admin_user_screen.dart';
import 'package:learningapp/admin/widgets/admin_hover_button.dart';

void main() {
  testWidgets('AdminUserScreen: Action toolbar contains "Thông báo" button and validates selection', (tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AdminUserScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Kiểm tra 4 nút trên thanh Action Toolbar thẳng hàng: Tạm khóa | Kích hoạt | Xóa | Thông báo
    expect(find.text('Tạm khóa'), findsOneWidget);
    expect(find.text('Kích hoạt'), findsOneWidget);
    expect(find.text('Xóa'), findsOneWidget);
    expect(find.text('Thông báo'), findsOneWidget);

    // 2. Kiểm tra nút "Thông báo" có icon notifications_active_outlined và tông màu vàng
    final notifBtnFinder = find.widgetWithText(AdminHoverButton, 'Thông báo');
    expect(notifBtnFinder, findsOneWidget);

    final hoverButton = tester.widget<AdminHoverButton>(notifBtnFinder);
    expect(hoverButton.icon, Icons.notifications_active_outlined);
    expect(hoverButton.textColor, const Color(0xFFB45309));
    expect(hoverButton.borderColor, const Color(0xFFFDE68A));

    // 3. Bấm vào nút "Thông báo" khi chưa chọn tài khoản nào -> hiển thị Toast cảnh báo
    await tester.tap(notifBtnFinder);
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng chọn ít nhất một tài khoản để gửi thông báo!'), findsOneWidget);
  });
}
