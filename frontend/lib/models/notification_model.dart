// =========================================================================================
// [TÊN FILE: notification_model.dart]
// [VỊ TRÍ]: lib/models/notification_model.dart
// [TẦNG KIẾN TRÚC]: Model (Mô hình MVC)
// [MỤC ĐÍCH]: Đại diện cho thực thể Thông báo người dùng trong ứng dụng học tập.
// Ánh xạ dữ liệu từ bảng 'notifications' trong PostgreSQL.
// Cung cấp hàm getRelativeTime() tính toán khoảng cách thời gian từ lúc tạo tới lúc người dùng mở chuông.
// =========================================================================================

class NotificationModel {
  final String id;
  final String userId;
  final String type;
  final String title;
  final String? body;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      type: json['type']?.toString() ?? 'system',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString(),
      isRead: json['isRead'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'type': type,
      'title': title,
      'body': body,
      'isRead': isRead,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Tính toán khoảng thời gian hiển thị (ví dụ: "Vừa xong", "5 phút trước", "2 giờ trước", "1 ngày trước").
  /// [relativeTo]: Thời điểm đối chiếu (thời điểm người dùng bấm vào chuông).
  /// Nếu không truyền, mặc định lấy thời gian hiện tại.
  String getRelativeTime({DateTime? relativeTo}) {
    final now = relativeTo ?? DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.isNegative || difference.inSeconds < 60) {
      return 'Vừa xong';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inDays < 30) {
      return '${difference.inDays} ngày trước';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months tháng trước';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years năm trước';
    }
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? type,
    String? title,
    String? body,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
