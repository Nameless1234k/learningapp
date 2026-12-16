import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/admin/controllers/admin_document_controller.dart';
import 'package:learningapp/admin/controllers/admin_user_controller.dart';
import 'package:learningapp/admin/models/admin_document_model.dart';
import 'package:learningapp/admin/models/admin_user_model.dart';
import 'package:learningapp/admin/screens/admin_document_screen.dart';
import 'package:learningapp/admin/screens/admin_layout.dart';
import 'package:learningapp/admin/screens/admin_login_screen.dart';
import 'package:learningapp/admin/screens/admin_user_screen.dart';
import 'package:learningapp/admin/widgets/create_user_dialog.dart';
import 'package:learningapp/lecturer/screens/lecturer_layout.dart';
import 'package:learningapp/services/user_session.dart';
import 'package:learningapp/widgets/auth_wrapper.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    UserSession.currentUserId = null;
    UserSession.currentToken = null;
    UserSession.currentEmail = null;
    UserSession.currentFullName = null;
    UserSession.currentRole = null;
  });

  group('Role & Portal Split Tests', () {
    test('TC-SPLIT-01: UserSession nhận diện đúng ADMIN, LECTURER, USER', () async {
      await UserSession.saveSession(
        userId: 'lec_1',
        token: 'tok_lec',
        email: 'gv@gmail.com',
        fullName: 'Giang Vien A',
        role: 'LECTURER',
      );
      expect(UserSession.isLecturer, isTrue);
      expect(UserSession.isAdmin, isFalse);
      expect(UserSession.isUser, isFalse);
      expect(UserSession.canAccessPortal, isTrue);

      await UserSession.saveSession(
        userId: 'ad_1',
        token: 'tok_ad',
        email: 'ad@gmail.com',
        fullName: 'Admin A',
        role: 'ADMIN',
      );
      expect(UserSession.isAdmin, isTrue);
      expect(UserSession.isLecturer, isFalse);
      expect(UserSession.canAccessPortal, isTrue);

      await UserSession.saveSession(
        userId: 'u_1',
        token: 'tok_u',
        email: 'u@gmail.com',
        fullName: 'User A',
        role: 'USER',
      );
      expect(UserSession.isUser, isTrue);
      expect(UserSession.canAccessPortal, isFalse);
    });

    testWidgets('TC-SPLIT-02: AuthWrapper với cổng chung điều hướng đúng Admin vs Lecturer và chặn User', (tester) async {
      Widget buildPortalGate() {
        return MaterialApp(
          home: AuthWrapper(
            allowedRoles: const ['ADMIN', 'LECTURER'],
            authenticatedBuilder: (_) => UserSession.isAdmin
                ? const Scaffold(key: Key('admin_portal'), body: Text('Admin Portal'))
                : const Scaffold(key: Key('lecturer_portal'), body: Text('Lecturer Portal')),
            unauthenticatedScreen: const Scaffold(key: Key('login_portal'), body: Text('Login')),
          ),
        );
      }

      // 1. USER bị chặn về Login
      SharedPreferences.setMockInitialValues({
        'user_session_user_id': 'u_1',
        'user_session_token': 't_1',
        'user_session_role': 'USER',
      });
      await UserSession.init();
      await tester.pumpWidget(buildPortalGate());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login_portal')), findsOneWidget);

      // 2. ADMIN vào Admin Portal
      SharedPreferences.setMockInitialValues({
        'user_session_user_id': 'a_1',
        'user_session_token': 't_a',
        'user_session_role': 'ADMIN',
      });
      await UserSession.init();
      await tester.pumpWidget(buildPortalGate());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('admin_portal')), findsOneWidget);

      // 3. LECTURER vào Lecturer Portal
      SharedPreferences.setMockInitialValues({
        'user_session_user_id': 'l_1',
        'user_session_token': 't_l',
        'user_session_role': 'LECTURER',
      });
      await UserSession.init();
      await tester.pumpWidget(buildPortalGate());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lecturer_portal')), findsOneWidget);
    });

    test('TC-SPLIT-03: AdminUserController sắp xếp ADMIN -> LECTURER -> USER và lọc Giảng viên', () {
      final controller = AdminUserController();
      final user = AdminUserModel(
        id: 'u1',
        lastName: 'U',
        firstName: 'User',
        fullName: 'U User',
        email: 'u@gmail.com',
        role: 'USER',
        isActive: true,
        createdAt: '2026-01-01 10:00:00',
      );
      final lecturer = AdminUserModel(
        id: 'l1',
        lastName: 'L',
        firstName: 'Lecturer',
        fullName: 'L Lecturer',
        email: 'l@gmail.com',
        role: 'LECTURER',
        isActive: true,
        createdAt: '2026-02-01 10:00:00',
      );
      final admin = AdminUserModel(
        id: 'a1',
        lastName: 'A',
        firstName: 'Admin',
        fullName: 'A Admin',
        email: 'a@gmail.com',
        role: 'ADMIN',
        isActive: true,
        createdAt: '2026-03-01 10:00:00',
      );

      controller.allUsers.addAll([user, lecturer, admin]);
      expect(controller.filteredUsers.map((e) => e.role).toList(), ['ADMIN', 'LECTURER', 'USER']);

      controller.setRoleFilter('Giảng viên');
      expect(controller.filteredUsers.length, 1);
      expect(controller.filteredUsers.first.id, 'l1');

      controller.toggleSelect('l1');
      expect(controller.getSingleSelectedUserForRoleChange().id, 'l1');
    });

    test('TC-SPLIT-04: AdminDocumentModel parse JSON và AdminDocumentController hỗ trợ tab Tài liệu PDF', () {
      final doc = AdminDocumentModel.fromJson({
        'id': 'doc-1',
        'subjectId': 'sub-1',
        'subjectName': 'Triết học',
        'subjectCode': 'TH',
        'fileName': 'giao_trinh.pdf',
        'totalPages': 45,
        'fileSizeMb': 3.2,
        'linkedLessonsCount': 2,
        'createdAt': '2026-12-16 10:00:00',
        'updatedAt': '2026-12-16 10:00:00',
      });
      expect(doc.totalPages, 45);
      expect(doc.linkedLessonsCount, 2);

      final docCtrl = AdminDocumentController();
      docCtrl.documents.add(doc);
      expect(docCtrl.isLessonTab, isTrue);
      docCtrl.setSubTab(2);
      expect(docCtrl.isDocumentTab, isTrue);
      docCtrl.toggleSelectAll(true);
      expect(docCtrl.selectedItemIds, contains('doc-1'));
    });

    testWidgets('TC-SPLIT-05: AdminLayout và LecturerLayout tách biệt menu chức năng rõ ràng', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1366, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // AdminLayout chỉ có Tài khoản + Lịch sử hệ thống
      await tester.pumpWidget(const MaterialApp(home: AdminLayout()));
      await tester.pump();
      expect(find.text('Quản trị tài khoản'), findsWidgets);
      expect(find.text('Lịch sử hệ thống'), findsOneWidget);
      expect(find.text('Học liệu & Bài học'), findsNothing);
      expect(find.text('Câu hỏi & Đề thi'), findsNothing);

      // LecturerLayout chỉ có Học liệu & Bài học + Câu hỏi & Đề thi (responsive rộng + hẹp)
      await tester.pumpWidget(const MaterialApp(home: LecturerLayout()));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Học liệu & Bài học'), findsOneWidget);
      expect(find.text('Câu hỏi & Đề thi'), findsOneWidget);
      expect(find.text('Quản trị tài khoản'), findsNothing);
      expect(find.text('Lịch sử hệ thống'), findsNothing);

      await tester.binding.setSurfaceSize(const Size(640, 720));
      await tester.pumpWidget(const MaterialApp(home: LecturerLayout()));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('App learning — Giảng viên'), findsOneWidget);
    });

    testWidgets('TC-SPLIT-06: AdminUserScreen có nút Thêm tài khoản & Phân quyền và AdminDocumentScreen có 3 tab', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AdminUserScreen())));
      await tester.pumpAndSettle();
      expect(find.text('Thêm tài khoản'), findsOneWidget);
      expect(find.text('Phân quyền'), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AdminDocumentScreen())));
      await tester.pumpAndSettle();
      expect(find.text('Bài học'), findsOneWidget);
      expect(find.text('Môn học'), findsOneWidget);
      expect(find.text('Tài liệu PDF'), findsOneWidget);
    });

    testWidgets('TC-SPLIT-07: AdminLoginScreen hiển thị cổng đăng nhập chung và CreateUserDialog kiểm tra Nhập lại mật khẩu', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: AdminLoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('ĐĂNG NHẬP HỆ THỐNG'), findsOneWidget);
      expect(find.text('Cổng Quản trị viên & Giảng viên'), findsOneWidget);

      bool savedCalled = false;
      String? capturedConfirm;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  CreateUserDialog.show(
                    ctx,
                    onSave: ({
                      required firstName,
                      required lastName,
                      required email,
                      phone,
                      required password,
                      required confirmPassword,
                      required role,
                    }) async {
                      savedCalled = true;
                      capturedConfirm = confirmPassword;
                    },
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm tài khoản mới'), findsOneWidget);
      expect(find.text('Nhập lại mật khẩu *'), findsOneWidget);

      // 1. Submit trống -> báo lỗi validate, chưa gọi onSave
      await tester.tap(find.text('Tạo tài khoản'));
      await tester.pumpAndSettle();
      expect(savedCalled, isFalse);
      expect(find.text('Vui lòng nhập đầy đủ thông tin'), findsWidgets);

      // 2. Nhập mật khẩu và nhập lại mật khẩu không khớp -> báo lỗi
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Nguyen');
      await tester.enterText(fields.at(1), 'An');
      await tester.enterText(fields.at(2), 'gv.moi@gmail.com');
      await tester.enterText(fields.at(4), 'Password@123');
      await tester.enterText(fields.at(5), 'Different@123');

      await tester.tap(find.text('Tạo tài khoản'));
      await tester.pumpAndSettle();
      expect(savedCalled, isFalse);
      expect(find.text('Mật khẩu xác nhận không khớp'), findsOneWidget);

      // 3. Nhập lại mật khẩu khớp -> gọi onSave thành công
      await tester.enterText(fields.at(5), 'Password@123');
      await tester.tap(find.text('Tạo tài khoản'));
      await tester.pumpAndSettle();
      expect(savedCalled, isTrue);
      expect(capturedConfirm, 'Password@123');
    });

    test('TC-SPLIT-08: AdminUserController.createUser chặn mật khẩu nhập lại không khớp qua AppValidator', () async {
      final controller = AdminUserController();
      expect(
        () => controller.createUser(
          firstName: 'An',
          lastName: 'Nguyen',
          email: 'gv@gmail.com',
          password: 'Password@123',
          confirmPassword: 'Wrong@123',
          role: 'LECTURER',
        ),
        throwsA(predicate((e) => e.toString().contains('Mật khẩu xác nhận không khớp'))),
      );
    });
  });
}
