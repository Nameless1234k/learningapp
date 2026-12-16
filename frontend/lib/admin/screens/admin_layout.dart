import 'package:flutter/material.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/portal_layout_shell.dart';
import 'admin_system_log_screen.dart';
import 'admin_user_screen.dart';

// =========================================================================================
// [TÊN FILE]: admin_layout.dart
// [VỊ TRÍ]: lib/admin/screens/admin_layout.dart
// [TẦNG KIẾN TRÚC]: Layout chính cho Quản trị viên (ADMIN - Tái sử dụng PortalLayoutShell)
// [MỤC ĐÍCH]: Hiển thị giao diện tách biệt chỉ dành cho ADMIN (Quản trị tài khoản & Lịch sử).
// =========================================================================================

class AdminLayout extends StatelessWidget {
  const AdminLayout({super.key});

  @override
  Widget build(BuildContext context) {
    return PortalLayoutShell(
      compactAppBarTitle: 'App learning — Admin',
      screens: const [
        AdminUserScreen(),      // Menu 0: Quản trị tài khoản
        AdminSystemLogScreen(), // Menu 1: Lịch sử hệ thống
      ],
      sidebarBuilder: ({
        required int selectedIndex,
        required Function(int index) onSelectTab,
        required VoidCallback onLogout,
      }) =>
          AdminSidebar(
        selectedIndex: selectedIndex,
        onSelectTab: onSelectTab,
        onLogout: onLogout,
      ),
    );
  }
}
