import 'package:flutter/material.dart';
import '../../admin/widgets/portal_sidebar.dart';

// =========================================================================================
// [TÊN FILE]: lecturer_sidebar.dart
// [VỊ TRÍ]: lib/lecturer/widgets/lecturer_sidebar.dart
// [TẦNG KIẾN TRÚC]: Widget View (MVC - Tái sử dụng PortalSidebar)
// [MỤC ĐÍCH]: Sidebar riêng cho Giảng viên (LECTURER) gồm: Học liệu & Bài học, Câu hỏi & Đề thi.
// =========================================================================================

class LecturerSidebar extends StatelessWidget {
  final int selectedIndex;
  final Function(int index) onSelectTab;
  final VoidCallback onLogout;

  const LecturerSidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return PortalSidebar(
      portalSubtitle: 'Cổng Giảng viên',
      roleLabel: 'Giảng viên',
      defaultUserName: 'Giảng viên',
      defaultAvatarLetter: 'G',
      accentColor: const Color(0xFF1D4ED8),
      fallbackIcon: Icons.menu_book_rounded,
      items: const [
        PortalSidebarItem(index: 0, icon: Icons.menu_book_outlined, title: 'Học liệu & Bài học'),
        PortalSidebarItem(index: 1, icon: Icons.assignment_outlined, title: 'Câu hỏi & Đề thi'),
      ],
      selectedIndex: selectedIndex,
      onSelectTab: onSelectTab,
      onLogout: onLogout,
    );
  }
}
