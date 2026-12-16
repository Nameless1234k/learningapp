import 'package:flutter/material.dart';
import 'portal_sidebar.dart';

// =========================================================================================
// [TÊN FILE]: admin_sidebar.dart
// [VỊ TRÍ]: lib/admin/widgets/admin_sidebar.dart
// [TẦNG KIẾN TRÚC]: Widget View (MVC - Tái sử dụng PortalSidebar)
// [MỤC ĐÍCH]: Sidebar riêng cho Quản trị viên (ADMIN) gồm: Quản trị tài khoản & Lịch sử hệ thống.
// =========================================================================================

class AdminSidebar extends StatelessWidget {
  final int selectedIndex;
  final Function(int index) onSelectTab;
  final VoidCallback onLogout;

  const AdminSidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return PortalSidebar(
      portalSubtitle: 'Trang Admin',
      roleLabel: 'Admin',
      defaultUserName: 'Quản trị viên',
      defaultAvatarLetter: 'A',
      accentColor: const Color(0xFF26293D),
      fallbackIcon: Icons.school_rounded,
      items: const [
        PortalSidebarItem(index: 0, icon: Icons.people_outline, title: 'Quản trị tài khoản'),
        PortalSidebarItem(index: 1, icon: Icons.history_outlined, title: 'Lịch sử hệ thống'),
      ],
      selectedIndex: selectedIndex,
      onSelectTab: onSelectTab,
      onLogout: onLogout,
    );
  }
}
