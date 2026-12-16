import 'package:flutter/foundation.dart';
import '../../utils/app_validator.dart';
import '../models/admin_user_model.dart';
import '../services/admin_api_service.dart';

// =========================================================================================
// [TÊN FILE: admin_user_controller.dart]
// [VỊ TRÍ]: lib/admin/controllers/admin_user_controller.dart
// [MỤC ĐÍCH]: Controller quản lý State và Logic nghiệp vụ màn hình Quản trị người dùng (MVC).
// - Kế thừa ChangeNotifier để phát tín hiệu cập nhật giao diện tự động.
// - Tách biệt hoàn toàn khỏi Widget UI (AdminUserScreen), giúp code sạch sẽ và dễ test.
// =========================================================================================

class AdminUserController extends ChangeNotifier {
  final AdminApiService _apiService;
  bool _isDisposed = false;

  AdminUserController({AdminApiService? apiService})
      : _apiService = apiService ?? AdminApiService();

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  List<AdminUserModel> _allUsers = [];
  final Set<String> _selectedIds = {};
  String _selectedRoleFilter = 'Tất cả';
  bool _isLoading = false;
  String? _errorMessage;

  List<AdminUserModel> get allUsers => _allUsers;
  Set<String> get selectedIds => _selectedIds;
  String get selectedRoleFilter => _selectedRoleFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int _roleRank(String role) {
    switch (role.trim().toUpperCase()) {
      case 'ADMIN':
        return 0;
      case 'LECTURER':
        return 1;
      default:
        return 2;
    }
  }

  /// Danh sách người dùng sau khi áp dụng bộ lọc và sắp xếp nghiệp vụ
  List<AdminUserModel> get filteredUsers {
    List<AdminUserModel> list = _allUsers;
    if (_selectedRoleFilter != 'Tất cả') {
      final targetRole = _selectedRoleFilter == 'Giảng viên'
          ? 'LECTURER'
          : _selectedRoleFilter.toUpperCase();
      list = list.where((u) => u.role.toUpperCase() == targetRole).toList();
    } else {
      list = List.from(list);
    }

    // Sắp xếp:
    // 1. ADMIN -> 2. LECTURER -> 3. USER
    // 4. Cùng vai trò: Sắp xếp theo ngày tạo sớm nhất lên trước (tăng dần)
    list.sort((a, b) {
      final rankCmp = _roleRank(a.role).compareTo(_roleRank(b.role));
      if (rankCmp != 0) return rankCmp;

      final parseA = DateTime.tryParse(a.createdAt);
      final parseB = DateTime.tryParse(b.createdAt);
      if (parseA != null && parseB != null) {
        return parseA.compareTo(parseB);
      }
      return a.createdAt.compareTo(b.createdAt);
    });
    return list;
  }

  /// Danh sách ID hợp lệ được chọn (tự động loại trừ tài khoản ADMIN khỏi thao tác khóa/xóa)
  List<String> get validSelectedNonAdminIds {
    return _selectedIds.where((id) {
      final u = _allUsers.firstWhere(
        (x) => x.id == id,
        orElse: () => AdminUserModel(
          id: '',
          lastName: '',
          firstName: '',
          fullName: '',
          email: '',
          role: 'USER',
          isActive: false,
          createdAt: '',
        ),
      );
      return u.role.toUpperCase() != 'ADMIN';
    }).toList();
  }

  /// Tải danh sách người dùng từ API Backend
  Future<void> loadUsers({String? keyword}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final list = await _apiService.getUsers(keyword: keyword);
      _allUsers = list;
      _isLoading = false;
      _selectedIds.clear();
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll("Exception: ", "");
      notifyListeners();
    }
  }

  /// Đổi bộ lọc vai trò (Tất cả / User / Admin)
  void setRoleFilter(String role) {
    if (_selectedRoleFilter != role) {
      _selectedRoleFilter = role;
      notifyListeners();
    }
  }

  /// Chọn / Bỏ chọn 1 tài khoản cụ thể
  void toggleSelect(String id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    notifyListeners();
  }

  /// Chọn tất cả / Bỏ chọn tất cả người dùng không phải ADMIN
  void toggleSelectAll(bool? val) {
    final nonAdminUsers = filteredUsers.where((u) => u.role.toUpperCase() != 'ADMIN').toList();
    if (val == true) {
      _selectedIds.addAll(nonAdminUsers.map((u) => u.id));
    } else {
      _selectedIds.removeAll(nonAdminUsers.map((u) => u.id));
    }
    notifyListeners();
  }

  /// Tạm khóa các tài khoản đã chọn (bảo vệ tài khoản ADMIN)
  Future<void> lockSelectedUsers({String? currentKeyword}) async {
    final validIds = validSelectedNonAdminIds;
    if (validIds.isEmpty) {
      throw Exception('Vui lòng chọn ít nhất một tài khoản (không thể thao tác trên Quản trị viên)!');
    }
    await _apiService.bulkUpdateStatus(validIds, false);
    await loadUsers(keyword: currentKeyword);
  }

  /// Kích hoạt các tài khoản đã chọn
  Future<void> activateSelectedUsers({String? currentKeyword}) async {
    final validIds = validSelectedNonAdminIds;
    if (validIds.isEmpty) {
      throw Exception('Vui lòng chọn ít nhất một tài khoản (không thể thao tác trên Quản trị viên)!');
    }
    await _apiService.bulkUpdateStatus(validIds, true);
    await loadUsers(keyword: currentKeyword);
  }

  /// Xóa các tài khoản đã chọn
  Future<void> deleteSelectedUsers({String? currentKeyword}) async {
    final validIds = validSelectedNonAdminIds;
    if (validIds.isEmpty) {
      throw Exception('Vui lòng chọn ít nhất một tài khoản (không thể thao tác trên Quản trị viên)!');
    }
    await _apiService.bulkDeleteUsers(validIds);
    await loadUsers(keyword: currentKeyword);
  }

  /// Gửi thông báo tới các tài khoản đã chọn trong bảng
  Future<int> sendNotificationToSelectedUsers({
    required String type,
    required String title,
    String? body,
  }) async {
    final ids = _selectedIds.toList();
    if (ids.isEmpty) {
      throw Exception('Vui lòng chọn ít nhất một tài khoản để gửi thông báo!');
    }
    final count = await _apiService.sendNotification(
      userIds: ids,
      type: type,
      title: title,
      body: body,
    );
    // Tự động bỏ chọn các tài khoản sau khi gửi thành công
    _selectedIds.clear();
    notifyListeners();
    return count;
  }

  /// Lấy đúng 1 tài khoản (không phải ADMIN) đang chọn để phân quyền
  AdminUserModel getSingleSelectedUserForRoleChange() {
    final validIds = validSelectedNonAdminIds;
    if (validIds.isEmpty) {
      throw Exception('Vui lòng chọn 1 tài khoản (không phải Quản trị viên) để phân quyền!');
    }
    if (validIds.length > 1) {
      throw Exception('Vui lòng chỉ chọn đúng 1 tài khoản để phân quyền!');
    }
    return _allUsers.firstWhere((u) => u.id == validIds.first);
  }

  /// Tạo tài khoản mới (Giảng viên hoặc Học viên) - tái sử dụng AppValidator chuẩn MVC
  Future<void> createUser({
    required String firstName,
    required String lastName,
    required String email,
    String? phone,
    required String password,
    required String confirmPassword,
    required String role,
    String? currentKeyword,
  }) async {
    final validationError = AppValidator.validateNames(firstName, lastName) ??
        AppValidator.validateEmail(email) ??
        AppValidator.validatePhone(phone) ??
        AppValidator.validatePassword(password, confirmPassword: confirmPassword, minLength: 8);
    if (validationError != null) {
      throw Exception(validationError);
    }

    await _apiService.createUser(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      password: password,
      confirmPassword: confirmPassword,
      role: role,
    );
    await loadUsers(keyword: currentKeyword);
  }

  /// Cập nhật vai trò tài khoản (USER <-> LECTURER)
  Future<void> updateUserRole({
    required String id,
    required String role,
    String? currentKeyword,
  }) async {
    await _apiService.updateUserRole(id, role);
    await loadUsers(keyword: currentKeyword);
  }
}
