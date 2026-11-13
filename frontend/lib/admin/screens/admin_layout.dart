import 'package:flutter/material.dart';
import '../../services/user_session.dart';
import '../widgets/admin_sidebar.dart';
import 'admin_login_screen.dart';
import 'admin_user_screen.dart';
import 'admin_document_screen.dart';
import 'admin_exam_screen.dart';

class AdminLayout extends StatefulWidget {
  const AdminLayout({super.key});

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout> {
  int _currentTabIndex = 0;

  final List<Widget> _screens = const [
    AdminUserScreen(),       // Menu 0: Quản trị tài khoản
    AdminDocumentScreen(),   // Menu 1: Quản trị tài liệu (gồm Tab Bài học & Môn học)
    AdminExamScreen(),       // Menu 2: Quản trị đề thi
  ];

  void _logout() async {
    await UserSession.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: Row(
        children: [
          // Sidebar menu bên trái (chuẩn theo ảnh Web 1920)
          AdminSidebar(
            selectedIndex: _currentTabIndex,
            onSelectTab: (index) {
              setState(() => _currentTabIndex = index);
            },
            onLogout: _logout,
          ),

          // Nội dung màn hình tương ứng bên phải
          Expanded(
            child: _screens[_currentTabIndex],
          ),
        ],
      ),
    );
  }
}
