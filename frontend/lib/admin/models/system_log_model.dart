class SystemLogModel {
  final String id;
  final String? actorId;
  final String? actorEmail;
  final String? actorName;
  final String? actorRole;
  final String module;
  final String action;
  final String? targetType;
  final String? targetId;
  final String? targetLabel;
  final String description;
  final String? metadata;
  final String? ipAddress;
  final String status;
  final String createdAt;

  SystemLogModel({
    required this.id,
    this.actorId,
    this.actorEmail,
    this.actorName,
    this.actorRole,
    required this.module,
    required this.action,
    this.targetType,
    this.targetId,
    this.targetLabel,
    required this.description,
    this.metadata,
    this.ipAddress,
    required this.status,
    required this.createdAt,
  });

  factory SystemLogModel.fromJson(Map<String, dynamic> json) {
    return SystemLogModel(
      id: json['id']?.toString() ?? '',
      actorId: json['actorId']?.toString(),
      actorEmail: json['actorEmail']?.toString(),
      actorName: json['actorName']?.toString(),
      actorRole: json['actorRole']?.toString(),
      module: json['module']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      targetType: json['targetType']?.toString(),
      targetId: json['targetId']?.toString(),
      targetLabel: json['targetLabel']?.toString(),
      description: json['description']?.toString() ?? '',
      metadata: json['metadata']?.toString(),
      ipAddress: json['ipAddress']?.toString(),
      status: json['status']?.toString() ?? 'SUCCESS',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class SystemLogPageModel {
  final List<SystemLogModel> items;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  SystemLogPageModel({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  factory SystemLogPageModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    return SystemLogPageModel(
      items: rawItems
          .map((e) => SystemLogModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      page: (json['page'] as num?)?.toInt() ?? 0,
      size: (json['size'] as num?)?.toInt() ?? 20,
      totalElements: (json['totalElements'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
    );
  }
}

class SystemLogFilterOption {
  final String value;
  final String label;

  const SystemLogFilterOption({required this.value, required this.label});

  factory SystemLogFilterOption.fromJson(Map<String, dynamic> json) {
    return SystemLogFilterOption(
      value: json['value']?.toString() ?? 'ALL',
      label: json['label']?.toString() ?? '',
    );
  }
}

class SystemLogFiltersModel {
  final List<SystemLogFilterOption> modules;
  final List<SystemLogFilterOption> actions;
  final List<SystemLogFilterOption> roles;
  final List<SystemLogFilterOption> statuses;

  const SystemLogFiltersModel({
    required this.modules,
    required this.actions,
    required this.roles,
    required this.statuses,
  });

  factory SystemLogFiltersModel.defaults() {
    return const SystemLogFiltersModel(
      modules: [
        SystemLogFilterOption(value: 'ALL', label: 'Tất cả phân hệ'),
        SystemLogFilterOption(value: 'AUTH', label: 'Xác thực (AUTH)'),
        SystemLogFilterOption(value: 'USER', label: 'Tài khoản (USER)'),
        SystemLogFilterOption(value: 'SUBJECT', label: 'Môn học (SUBJECT)'),
        SystemLogFilterOption(value: 'LESSON', label: 'Bài học (LESSON)'),
        SystemLogFilterOption(value: 'DOCUMENT', label: 'Tài liệu (DOCUMENT)'),
        SystemLogFilterOption(value: 'EXAM', label: 'Đề thi & Câu hỏi (EXAM)'),
        SystemLogFilterOption(value: 'NOTIFICATION', label: 'Thông báo (NOTIFICATION)'),
      ],
      actions: [
        SystemLogFilterOption(value: 'ALL', label: 'Tất cả hành động'),
        SystemLogFilterOption(value: 'LOGIN', label: 'Đăng nhập'),
        SystemLogFilterOption(value: 'REGISTER', label: 'Đăng ký'),
        SystemLogFilterOption(value: 'RESET_PASSWORD', label: 'Đặt lại mật khẩu'),
        SystemLogFilterOption(value: 'CREATE', label: 'Thêm mới'),
        SystemLogFilterOption(value: 'UPDATE', label: 'Cập nhật'),
        SystemLogFilterOption(value: 'DELETE', label: 'Xóa'),
        SystemLogFilterOption(value: 'BULK_DELETE', label: 'Xóa hàng loạt'),
        SystemLogFilterOption(value: 'LOCK_USER', label: 'Khóa tài khoản'),
        SystemLogFilterOption(value: 'UNLOCK_USER', label: 'Mở khóa tài khoản'),
        SystemLogFilterOption(value: 'UPDATE_ROLE', label: 'Đổi vai trò'),
        SystemLogFilterOption(value: 'SEND_NOTIFICATION', label: 'Gửi thông báo'),
      ],
      roles: [
        SystemLogFilterOption(value: 'ALL', label: 'Tất cả vai trò'),
        SystemLogFilterOption(value: 'ADMIN', label: 'Admin'),
        SystemLogFilterOption(value: 'LECTURER', label: 'Giảng viên'),
        SystemLogFilterOption(value: 'USER', label: 'Học viên'),
        SystemLogFilterOption(value: 'SYSTEM', label: 'Hệ thống'),
      ],
      statuses: [
        SystemLogFilterOption(value: 'ALL', label: 'Tất cả trạng thái'),
        SystemLogFilterOption(value: 'SUCCESS', label: 'Thành công'),
        SystemLogFilterOption(value: 'FAILED', label: 'Thất bại'),
      ],
    );
  }

  factory SystemLogFiltersModel.fromJson(Map<String, dynamic> json) {
    List<SystemLogFilterOption> parseList(String key) {
      final raw = json[key] as List?;
      if (raw == null) return const [];
      return raw
          .map((e) => SystemLogFilterOption.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    return SystemLogFiltersModel(
      modules: parseList('modules'),
      actions: parseList('actions'),
      roles: parseList('roles'),
      statuses: parseList('statuses'),
    );
  }
}
