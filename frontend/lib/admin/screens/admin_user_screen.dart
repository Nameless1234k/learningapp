import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../controllers/admin_user_controller.dart';
import '../models/admin_user_model.dart';
import '../widgets/delete_confirm_dialog.dart';
import '../widgets/status_confirm_dialog.dart';
import '../widgets/admin_hover_button.dart';
import '../widgets/admin_responsive_toolbar.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_notification_dialog.dart';
import '../widgets/admin_role_badge.dart';
import '../widgets/change_role_dialog.dart';
import '../widgets/create_user_dialog.dart';
import '../../utils/app_toast.dart';

// =========================================================================================
// [TÊN FILE: admin_user_screen.dart]
// [VỊ TRÍ]: lib/admin/screens/admin_user_screen.dart
// [MỤC ĐÍCH]: Màn hình Quản trị người dùng (View trong mô hình MVC).
// - Đã được tách toàn bộ logic nghiệp vụ và state sang AdminUserController.
// - File chỉ giữ lại phần hiển thị giao diện thuần túy, sạch sẽ và dễ bảo trì.
// =========================================================================================

class AdminUserScreen extends StatefulWidget {
  const AdminUserScreen({super.key});

  @override
  State<AdminUserScreen> createState() => _AdminUserScreenState();
}

class _AdminUserScreenState extends State<AdminUserScreen> {
  final AdminUserController _controller = AdminUserController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleLockAction() async {
    final validCount = _controller.validSelectedNonAdminIds.length;
    if (validCount == 0) {
      _showToast('Vui lòng chọn ít nhất một tài khoản (không thể thao tác trên Quản trị viên)!', isError: true);
      return;
    }

    final confirmed = await StatusConfirmDialog.show(
      context,
      title: 'Tạm khóa tài khoản',
      message: 'Chuyển $validCount tài khoản sang trạng thái tạm khóa?',
      isLockAction: true,
    );

    if (confirmed == true) {
      try {
        await _controller.lockSelectedUsers(currentKeyword: _searchController.text);
        if (!mounted) return;
        _showToast('Đã tạm khóa các tài khoản đã chọn!');
      } catch (e) {
        if (!mounted) return;
        _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
      }
    }
  }

  Future<void> _handleActivateAction() async {
    final validCount = _controller.validSelectedNonAdminIds.length;
    if (validCount == 0) {
      _showToast('Vui lòng chọn ít nhất một tài khoản (không thể thao tác trên Quản trị viên)!', isError: true);
      return;
    }

    final confirmed = await StatusConfirmDialog.show(
      context,
      title: 'Kích hoạt tài khoản',
      message: 'Chuyển $validCount tài khoản sang trạng thái hoạt động?',
      isLockAction: false,
    );

    if (confirmed == true) {
      try {
        await _controller.activateSelectedUsers(currentKeyword: _searchController.text);
        if (!mounted) return;
        _showToast('Đã kích hoạt các tài khoản đã chọn!');
      } catch (e) {
        if (!mounted) return;
        _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
      }
    }
  }

  Future<void> _handleDeleteAction() async {
    final validCount = _controller.validSelectedNonAdminIds.length;
    if (validCount == 0) {
      _showToast('Vui lòng chọn ít nhất một tài khoản (không thể thao tác trên Quản trị viên)!', isError: true);
      return;
    }

    final confirmed = await DeleteConfirmDialog.show(
      context,
      title: 'Xóa tài khoản',
      message: 'Bạn có chắc chắn muốn xóa $validCount tài khoản đã chọn?\nThao tác này không thể hoàn tác.',
    );

    if (confirmed == true) {
      try {
        await _controller.deleteSelectedUsers(currentKeyword: _searchController.text);
        if (!mounted) return;
        _showToast('Đã xóa thành công $validCount tài khoản!');
      } catch (e) {
        if (!mounted) return;
        _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
      }
    }
  }

  Future<void> _handleNotificationAction() async {
    final selectedCount = _controller.selectedIds.length;
    if (selectedCount == 0) {
      _showToast('Vui lòng chọn ít nhất một tài khoản để gửi thông báo!', isError: true);
      return;
    }

    await AdminNotificationDialog.show(
      context,
      targetUserCount: selectedCount,
      onSend: (type, title, body) async {
        final count = await _controller.sendNotificationToSelectedUsers(
          type: type,
          title: title,
          body: body,
        );
        if (!mounted) return;
        _showToast('Đã gửi thông báo thành công đến $count tài khoản!');
      },
    );
  }

  Future<void> _handleAddUserAction() async {
    final created = await CreateUserDialog.show(
      context,
      onSave: ({
        required firstName,
        required lastName,
        required email,
        phone,
        required password,
        required confirmPassword,
        required role,
      }) async {
        await _controller.createUser(
          firstName: firstName,
          lastName: lastName,
          email: email,
          phone: phone,
          password: password,
          confirmPassword: confirmPassword,
          role: role,
          currentKeyword: _searchController.text,
        );
      },
    );
    if (created == true && mounted) {
      _showToast('Đã tạo tài khoản thành công!');
    }
  }

  Future<void> _handleChangeRoleAction() async {
    final AdminUserModel user;
    try {
      user = _controller.getSingleSelectedUserForRoleChange();
    } catch (e) {
      _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
      return;
    }

    final changed = await ChangeRoleDialog.show(
      context,
      user: user,
      onSave: (newRole) async {
        await _controller.updateUserRole(
          id: user.id,
          role: newRole,
          currentKeyword: _searchController.text,
        );
      },
    );
    if (changed == true && mounted) {
      _showToast('Đã cập nhật vai trò tài khoản thành công!');
    }
  }

  void _showToast(String message, {bool isError = false}) {
    AppToast.show(context, message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final displayUsers = _controller.filteredUsers;

        final isCompact = MediaQuery.sizeOf(context).width < 900;

        return Container(
          color: const Color(0xFFF3F4F6),
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 16 : 40,
            vertical: isCompact ? 20 : 32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Tiêu đề & Tổng số lượng tài khoản
              AdminPageHeader(
                title: 'Quản trị tài khoản',
                subtitle: 'Quản lý tài khoản Học viên & Giảng viên trong hệ thống',
                countLabel: '${displayUsers.length} tài khoản',
              ),
              const SizedBox(height: 24),

              // 2. Action Toolbar
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  AdminHoverButton(
                    onTap: _handleAddUserAction,
                    icon: Icons.person_add_alt_1_outlined,
                    label: 'Thêm tài khoản',
                    textColor: Colors.white,
                    backgroundColor: const Color(0xFF1E2238),
                    hoverBackgroundColor: const Color(0xFF334155),
                    borderColor: const Color(0xFF1E2238),
                    hoverBorderColor: const Color(0xFF334155),
                  ),
                  AdminHoverButton(
                    onTap: _handleChangeRoleAction,
                    icon: Icons.manage_accounts_outlined,
                    label: 'Phân quyền',
                    textColor: const Color(0xFF1D4ED8),
                    backgroundColor: Colors.white,
                    hoverBackgroundColor: const Color(0xFFEFF6FF),
                    borderColor: const Color(0xFFBFDBFE),
                    hoverBorderColor: const Color(0xFF3B82F6),
                    hoverTextColor: const Color(0xFF1E40AF),
                  ),
                  AdminHoverButton(
                    onTap: _handleLockAction,
                    icon: Icons.lock_outline,
                    label: 'Tạm khóa',
                    textColor: const Color(0xFF475569),
                    backgroundColor: Colors.white,
                    hoverBackgroundColor: const Color(0xFFF1F5F9),
                    borderColor: const Color(0xFFCBD5E1),
                    hoverBorderColor: const Color(0xFF94A3B8),
                  ),
                  AdminHoverButton(
                    onTap: _handleActivateAction,
                    icon: Icons.check_circle_outline,
                    label: 'Kích hoạt',
                    textColor: const Color(0xFF0F766E),
                    backgroundColor: Colors.white,
                    hoverBackgroundColor: const Color(0xFFF0FDF4),
                    borderColor: const Color(0xFFCBD5E1),
                    hoverBorderColor: const Color(0xFF86EFAC),
                    hoverTextColor: const Color(0xFF15803D),
                  ),
                  AdminHoverButton(
                    onTap: _handleDeleteAction,
                    icon: Icons.delete_outline,
                    label: 'Xóa',
                    textColor: const Color(0xFFDC2626),
                    backgroundColor: Colors.white,
                    hoverBackgroundColor: const Color(0xFFFEF2F2),
                    borderColor: const Color(0xFFFECACA),
                    hoverBorderColor: const Color(0xFFEF4444),
                    hoverTextColor: const Color(0xFFB91C1C),
                  ),
                  AdminHoverButton(
                    onTap: _handleNotificationAction,
                    icon: Icons.notifications_active_outlined,
                    label: 'Thông báo',
                    textColor: const Color(0xFFB45309), // Amber 700
                    backgroundColor: Colors.white,
                    hoverBackgroundColor: const Color(0xFFFFFBEB), // Amber 50
                    borderColor: const Color(0xFFFDE68A), // Amber 200
                    hoverBorderColor: const Color(0xFFF59E0B), // Amber 500
                    hoverTextColor: const Color(0xFF92400E), // Amber 800
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 3. Thanh Tìm kiếm & Dropdown lọc Role (tự co giãn/xuống hàng khi phóng to thu nhỏ)
              LayoutBuilder(
                builder: (context, constraints) {
                  final searchW = math.min(380.0, constraints.maxWidth);
                  return Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: searchW,
                        child: AdminSearchBar(
                          controller: _searchController,
                          hintText: 'Tìm kiếm theo tên, email...',
                          onSearch: (kw) => _controller.loadUsers(keyword: kw),
                          onClear: () => _controller.loadUsers(),
                        ),
                      ),
                      AdminFilterDropdown<String>(
                        value: _controller.selectedRoleFilter,
                        items: const [
                          DropdownMenuItem(value: 'Tất cả', child: Text('Tất cả')),
                          DropdownMenuItem(value: 'User', child: Text('User')),
                          DropdownMenuItem(value: 'Giảng viên', child: Text('Giảng viên')),
                          DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                        ],
                        onChanged: (val) {
                          if (val != null) _controller.setRoleFilter(val);
                        },
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),

              // 4. Bảng dữ liệu người dùng
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: _controller.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _controller.errorMessage != null
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(_controller.errorMessage!, style: const TextStyle(color: Colors.red)),
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                    onPressed: () => _controller.loadUsers(),
                                    child: const Text('Thử lại'),
                                  ),
                                ],
                              ),
                            )
                          : displayUsers.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Không có dữ liệu người dùng.',
                                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16),
                                  ),
                                )
                              : AdminHorizontalScrollTable(
                                  minWidth: 740,
                                  child: Column(
                                    children: [
                                    // Header bảng
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                      decoration: const BoxDecoration(
                                        border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                                      ),
                                      child: Row(
                                        children: [
                                          Builder(
                                            builder: (context) {
                                              final nonAdminUsers = displayUsers.where((u) => u.role.toUpperCase() != 'ADMIN').toList();
                                              final isAllSelected = nonAdminUsers.isNotEmpty &&
                                                  nonAdminUsers.every((u) => _controller.selectedIds.contains(u.id));

                                              return SizedBox(
                                                width: 40,
                                                child: Checkbox(
                                                  value: isAllSelected,
                                                  onChanged: nonAdminUsers.isEmpty
                                                      ? null
                                                      : (val) => _controller.toggleSelectAll(val),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(width: 16),
                                          const Expanded(flex: 3, child: Text('Người dùng', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 14))),
                                          const Expanded(flex: 2, child: Text('Vai trò', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 14))),
                                          const Expanded(flex: 2, child: Text('Số ĐT', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 14))),
                                          const Expanded(flex: 2, child: Text('Trạng thái', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 14))),
                                          const Expanded(flex: 2, child: Text('Ngày tạo', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 14))),
                                        ],
                                      ),
                                    ),

                                    // Danh sách dòng
                                    Expanded(
                                      child: ListView.separated(
                                        itemCount: displayUsers.length,
                                        separatorBuilder: (context, index) => const Divider(color: Color(0xFFE2E8F0), height: 1),
                                        itemBuilder: (context, index) {
                                          final user = displayUsers[index];
                                          final isAdmin = user.role.toUpperCase() == 'ADMIN';
                                          final isSelected = !isAdmin && _controller.selectedIds.contains(user.id);

                                          final initials = user.firstName.isNotEmpty
                                              ? user.firstName.substring(0, 1).toUpperCase()
                                              : 'U';

                                          return Material(
                                            color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
                                            child: InkWell(
                                              hoverColor: isAdmin ? Colors.transparent : const Color(0xFFF1F5F9),
                                              onTap: isAdmin ? null : () => _controller.toggleSelect(user.id),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                                                child: Row(
                                                  children: [
                                                    SizedBox(
                                                      width: 40,
                                                      child: isAdmin
                                                          ? const Center(
                                                              child: Tooltip(
                                                                message: 'Tài khoản Quản trị viên được bảo vệ',
                                                                child: Icon(Icons.shield_outlined, size: 20, color: Color(0xFF94A3B8)),
                                                              ),
                                                            )
                                                          : Checkbox(
                                                              value: isSelected,
                                                              onChanged: (val) => _controller.toggleSelect(user.id),
                                                            ),
                                                    ),
                                                    const SizedBox(width: 16),

                                                    // Cột Người dùng: Avatar tròn + Tên + Email
                                                    Expanded(
                                                      flex: 3,
                                                      child: Row(
                                                        children: [
                                                          Container(
                                                            width: 42,
                                                            height: 42,
                                                            decoration: const BoxDecoration(
                                                              color: Color(0xFF26293D),
                                                              shape: BoxShape.circle,
                                                            ),
                                                            child: Center(
                                                              child: Text(
                                                                initials,
                                                                style: const TextStyle(
                                                                  color: Colors.white,
                                                                  fontWeight: FontWeight.bold,
                                                                  fontSize: 16,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(width: 14),
                                                          Expanded(
                                                            child: Column(
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              children: [
                                                                Text(
                                                                  user.fullName,
                                                                  style: const TextStyle(
                                                                    fontSize: 15,
                                                                    fontWeight: FontWeight.bold,
                                                                    color: Color(0xFF1E2238),
                                                                  ),
                                                                ),
                                                                const SizedBox(height: 2),
                                                                Text(
                                                                  user.email,
                                                                  style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                                                                  overflow: TextOverflow.ellipsis,
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),

                                                    // Cột Vai trò (tái sử dụng AdminRoleBadge)
                                                    Expanded(
                                                      flex: 2,
                                                      child: Align(
                                                        alignment: Alignment.centerLeft,
                                                        child: AdminRoleBadge(role: user.role),
                                                      ),
                                                    ),

                                                    // Cột Số ĐT
                                                    Expanded(
                                                      flex: 2,
                                                      child: Text(
                                                        user.phone ?? '—',
                                                        style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
                                                      ),
                                                    ),

                                                    // Cột Trạng thái pill xanh hoặc vàng
                                                    Expanded(
                                                      flex: 2,
                                                      child: Align(
                                                        alignment: Alignment.centerLeft,
                                                        child: Container(
                                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                                          decoration: BoxDecoration(
                                                            color: user.isActive
                                                                ? const Color(0xFF86EFAC)
                                                                : const Color(0xFFFDE047),
                                                            borderRadius: BorderRadius.circular(16),
                                                          ),
                                                          child: Text(
                                                            user.isActive ? 'Hoạt động' : 'Tạm khóa',
                                                            style: TextStyle(
                                                              fontSize: 13,
                                                              fontWeight: FontWeight.w600,
                                                              color: user.isActive ? const Color(0xFF14532D) : const Color(0xFF78350F),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),

                                                    // Cột Ngày tạo
                                                    Expanded(
                                                      flex: 2,
                                                      child: Text(
                                                        user.createdAt,
                                                        style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
