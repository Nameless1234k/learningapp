import 'package:flutter/material.dart';
import '../../services/user_session.dart';
import '../screens/admin_login_screen.dart';

// =========================================================================================
// [TÊN FILE]: portal_layout_shell.dart
// [VỊ TRÍ]: lib/admin/widgets/portal_layout_shell.dart
// [TẦNG KIẾN TRÚC]: Layout Shell dùng chung (Ponytail DRY - Responsive MVC)
// [MỤC ĐÍCH]:
// - Đóng gói logic responsive (màn rộng >= 900px dùng Sidebar cố định, màn hẹp dùng Drawer)
//   và luồng đăng xuất chung cho cả AdminLayout và LecturerLayout.
// =========================================================================================

class PortalLayoutShell extends StatefulWidget {
  final String compactAppBarTitle;
  final List<Widget> screens;
  final Widget Function({
    required int selectedIndex,
    required Function(int index) onSelectTab,
    required VoidCallback onLogout,
  }) sidebarBuilder;

  const PortalLayoutShell({
    super.key,
    required this.compactAppBarTitle,
    required this.screens,
    required this.sidebarBuilder,
  });

  @override
  State<PortalLayoutShell> createState() => _PortalLayoutShellState();
}

class _PortalLayoutShellState extends State<PortalLayoutShell> {
  int _currentTabIndex = 0;

  Future<void> _logout() async {
    await UserSession.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 900;

        if (isCompact) {
          return Scaffold(
            backgroundColor: const Color(0xFFF3F4F6),
            appBar: AppBar(
              backgroundColor: const Color(0xFFECEEF1),
              foregroundColor: const Color(0xFF1E2238),
              elevation: 0,
              title: Text(
                widget.compactAppBarTitle,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1.5),
                child: Container(height: 1.5, color: const Color(0xFFCBD5E1)),
              ),
            ),
            drawer: Drawer(
              width: 280,
              child: widget.sidebarBuilder(
                selectedIndex: _currentTabIndex,
                onSelectTab: (index) {
                  setState(() => _currentTabIndex = index);
                  Navigator.of(context).pop();
                },
                onLogout: _logout,
              ),
            ),
            body: widget.screens[_currentTabIndex],
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          body: Row(
            children: [
              widget.sidebarBuilder(
                selectedIndex: _currentTabIndex,
                onSelectTab: (index) {
                  setState(() => _currentTabIndex = index);
                },
                onLogout: _logout,
              ),
              Expanded(
                child: widget.screens[_currentTabIndex],
              ),
            ],
          ),
        );
      },
    );
  }
}
