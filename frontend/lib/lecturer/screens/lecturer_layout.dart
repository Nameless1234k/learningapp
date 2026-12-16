import 'package:flutter/material.dart';
import '../../admin/screens/admin_document_screen.dart';
import '../../admin/screens/admin_exam_screen.dart';
import '../../admin/widgets/portal_layout_shell.dart';
import '../widgets/lecturer_sidebar.dart';

// =========================================================================================
// [TÊN FILE]: lecturer_layout.dart
// [VỊ TRÍ]: lib/lecturer/screens/lecturer_layout.dart
// [TẦNG KIẾN TRÚC]: Layout chính cho Giảng viên (LECTURER - Tái sử dụng PortalLayoutShell)
// [MỤC ĐÍCH]: Hiển thị giao diện tách biệt chỉ dành cho Giảng viên:
// - Tab 0: Học liệu & Bài học (Bài học, Môn học, Tài liệu PDF)
// - Tab 1: Câu hỏi & Đề thi
// =========================================================================================

class LecturerLayout extends StatelessWidget {
  const LecturerLayout({super.key});

  @override
  Widget build(BuildContext context) {
    return PortalLayoutShell(
      compactAppBarTitle: 'App learning — Giảng viên',
      screens: const [
        AdminDocumentScreen(),
        AdminExamScreen(),
      ],
      sidebarBuilder: ({
        required int selectedIndex,
        required Function(int index) onSelectTab,
        required VoidCallback onLogout,
      }) =>
          LecturerSidebar(
        selectedIndex: selectedIndex,
        onSelectTab: onSelectTab,
        onLogout: onLogout,
      ),
    );
  }
}
