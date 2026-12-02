import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/admin/screens/admin_layout.dart';
import 'package:learningapp/admin/widgets/admin_hover_button.dart';
import 'package:learningapp/admin/widgets/admin_responsive_toolbar.dart';
import 'package:learningapp/admin/widgets/admin_search_bar.dart';

void main() {
  group('Admin Responsive Layout & Overflow Prevention Tests', () {
    Future<void> pumpAtSize(WidgetTester tester, Size size, Widget child) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(home: child));
      await tester.pump();
    }

    testWidgets('AdminResponsiveToolbar + AdminFilterDropdown + AdminPageHeader không bị overflow khi thu hẹp hoặc phóng to', (tester) async {
      final sizes = [
        const Size(1920, 1080),
        const Size(1280, 720),
        const Size(960, 720),
        const Size(720, 640),
        const Size(420, 800),
      ];

      for (final size in sizes) {
        await pumpAtSize(
          tester,
          size,
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AdminPageHeader(
                    title: 'Quản trị tài liệu',
                    subtitle: 'Quản lý môn học, danh sách bài học và tài liệu PDF đính kèm',
                    countLabel: '12 bài học',
                  ),
                  const SizedBox(height: 16),
                  AdminResponsiveToolbar(
                    actions: [
                      AdminHoverButton(
                        onTap: () {},
                        icon: Icons.add,
                        label: 'Thêm bài học',
                        textColor: Colors.white,
                        backgroundColor: const Color(0xFF1E2238),
                        hoverBackgroundColor: const Color(0xFF334155),
                        borderColor: const Color(0xFF1E2238),
                        hoverBorderColor: const Color(0xFF334155),
                      ),
                      AdminHoverButton(
                        onTap: () {},
                        icon: Icons.edit_outlined,
                        label: 'Sửa',
                        textColor: const Color(0xFF1E2238),
                        backgroundColor: Colors.white,
                        hoverBackgroundColor: const Color(0xFFF1F5F9),
                        borderColor: const Color(0xFFCBD5E1),
                        hoverBorderColor: const Color(0xFF94A3B8),
                      ),
                      AdminHoverButton(
                        onTap: () {},
                        icon: Icons.delete_outline,
                        label: 'Xóa',
                        textColor: const Color(0xFFDC2626),
                        backgroundColor: Colors.white,
                        hoverBackgroundColor: const Color(0xFFFEF2F2),
                        borderColor: const Color(0xFFFECACA),
                        hoverBorderColor: const Color(0xFFEF4444),
                      ),
                    ],
                    searchBar: AdminSearchBar(
                      hintText: 'Tìm kiếm theo tên bài học...',
                      onSearch: (_) {},
                    ),
                    filter: AdminFilterDropdown<String?>(
                      value: 's1',
                      hintText: 'Môn học: tất cả',
                      items: const [
                        DropdownMenuItem<String?>(value: null, child: Text('Môn học: tất cả')),
                        DropdownMenuItem<String?>(
                          value: 's1',
                          child: Text('Chủ nghĩa xã hội khoa học và lý luận chính trị rất dài'),
                        ),
                      ],
                      onChanged: (_) {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull, reason: 'Overflow detected at size $size');
        expect(find.text('Thêm bài học'), findsOneWidget);
        expect(find.text('Sửa'), findsOneWidget);
        expect(find.text('Xóa'), findsOneWidget);
      }
    });

    testWidgets('AdminLayout chuyển đổi mượt giữa Sidebar (màn rộng) và Drawer (màn hẹp / zoom)', (tester) async {
      // Màn desktop rộng
      await pumpAtSize(tester, const Size(1366, 768), const AdminLayout());
      expect(tester.takeException(), isNull);
      expect(find.text('Quản trị tài khoản'), findsWidgets);

      // Màn thu nhỏ / zoom lớn (< 900px) -> dùng AppBar + Drawer, không tràn
      await pumpAtSize(tester, const Size(640, 720), const AdminLayout());
      expect(tester.takeException(), isNull);
      expect(find.text('App learning — Admin'), findsOneWidget);
    });
  });
}
