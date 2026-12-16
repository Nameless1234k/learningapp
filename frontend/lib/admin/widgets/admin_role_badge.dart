import 'package:flutter/material.dart';

// =========================================================================================
// [TÊN FILE]: admin_role_badge.dart
// [VỊ TRÍ]: lib/admin/widgets/admin_role_badge.dart
// [TẦNG KIẾN TRÚC]: Widget hiển thị dùng chung (Ponytail DRY)
// [MỤC ĐÍCH]: Chuẩn hóa nhãn và màu sắc hiển thị vai trò (Admin, Giảng viên, User/Hệ thống)
// dùng chung giữa AdminUserScreen và AdminSystemLogScreen.
// =========================================================================================

class AdminRoleBadge extends StatelessWidget {
  final String? role;
  final String userFallbackLabel;

  const AdminRoleBadge({
    super.key,
    required this.role,
    this.userFallbackLabel = 'User',
  });

  static String labelFor(String? role, {String userLabel = 'User'}) {
    switch (role?.trim().toUpperCase()) {
      case 'ADMIN':
        return 'Admin';
      case 'LECTURER':
        return 'Giảng viên';
      case 'USER':
        return userLabel;
      case 'SYSTEM':
        return 'Hệ thống';
      default:
        return role?.trim().isNotEmpty == true ? role! : 'Hệ thống';
    }
  }

  @override
  Widget build(BuildContext context) {
    final upper = role?.trim().toUpperCase() ?? '';
    final String label = labelFor(role, userLabel: userFallbackLabel);
    final Color bg;
    final Color fg;
    switch (upper) {
      case 'ADMIN':
        bg = const Color(0xFFEDE9FE);
        fg = const Color(0xFF5B21B6);
        break;
      case 'LECTURER':
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1D4ED8);
        break;
      default:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
