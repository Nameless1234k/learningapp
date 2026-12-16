import 'package:flutter/material.dart';
import '../../services/user_session.dart';

// =========================================================================================
// [TÊN FILE]: portal_sidebar.dart
// [VỊ TRÍ]: lib/admin/widgets/portal_sidebar.dart
// [TẦNG KIẾN TRÚC]: Widget dùng chung (Ponytail DRY - Tái sử dụng cho Admin & Giảng viên)
// [MỤC ĐÍCH]:
// - Cung cấp khung Sidebar thống nhất giữa giao diện Admin (AdminSidebar) và Giảng viên
//   (LecturerSidebar) mà vẫn tách biệt hoàn toàn danh sách menu và vai trò hiển thị.
// =========================================================================================

class PortalSidebarItem {
  final int index;
  final IconData icon;
  final String title;

  const PortalSidebarItem({
    required this.index,
    required this.icon,
    required this.title,
  });
}

class PortalSidebar extends StatelessWidget {
  final String portalSubtitle;
  final String roleLabel;
  final String defaultUserName;
  final String defaultAvatarLetter;
  final Color accentColor;
  final IconData fallbackIcon;
  final List<PortalSidebarItem> items;
  final int selectedIndex;
  final Function(int index) onSelectTab;
  final VoidCallback onLogout;

  const PortalSidebar({
    super.key,
    required this.portalSubtitle,
    required this.roleLabel,
    required this.defaultUserName,
    required this.defaultAvatarLetter,
    required this.accentColor,
    required this.fallbackIcon,
    required this.items,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = (UserSession.currentFullName != null && UserSession.currentFullName!.trim().isNotEmpty)
        ? UserSession.currentFullName!.trim()
        : (UserSession.currentEmail ?? defaultUserName);
    final avatarLetter = displayName.isNotEmpty ? displayName[0].toUpperCase() : defaultAvatarLetter;

    return Container(
      width: 280,
      decoration: const BoxDecoration(
        color: Color(0xFFECEEF1),
        border: Border(right: BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFD5D8DE), width: 1),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: accentColor,
                        child: Icon(fallbackIcon, color: Colors.white, size: 24),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'App learning',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          color: Color(0xFF1E2238),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        portalSubtitle,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          for (int i = 0; i < items.length; i++) ...[
            _buildPillItem(items[i]),
            if (i < items.length - 1) const SizedBox(height: 10),
          ],

          const Spacer(),
          const Divider(color: Color(0xFFCBD5E1), height: 1.5),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
                  child: Center(
                    child: Text(
                      avatarLetter,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          color: Color(0xFF1E2238),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        roleLabel,
                        style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onLogout,
                  tooltip: 'Đăng xuất',
                  icon: const Icon(Icons.logout, color: Color(0xFFEF4444), size: 22),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillItem(PortalSidebarItem item) {
    final isSelected = selectedIndex == item.index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: InkWell(
        onTap: () => onSelectTab(item.index),
        borderRadius: BorderRadius.circular(25),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF22263C) : const Color(0xFFDFE2E6),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(
            children: [
              Icon(
                item.icon,
                color: isSelected ? Colors.white : const Color(0xFF475569),
                size: 20,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  item.title,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF475569),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
