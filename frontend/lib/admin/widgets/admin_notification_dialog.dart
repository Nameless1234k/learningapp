import 'package:flutter/material.dart';
import '../services/admin_api_service.dart';

// =========================================================================================
// [TÊN FILE: admin_notification_dialog.dart]
// [VỊ TRÍ]: lib/admin/widgets/admin_notification_dialog.dart
// [MỤC ĐÍCH]: Hộp thoại nhập thông tin gửi thông báo cho tài khoản người dùng từ Admin.
// - Lấy danh sách loại thông báo (type) động từ Backend/Database API:
//   CHECK (type IN ('streak', 'reminder', 'system', 'quiz_result', 'new_document'))
// - title: Tiêu đề thông báo (bắt buộc, max 255 ký tự).
// - body: Nội dung chi tiết (tùy chọn).
// =========================================================================================

class AdminNotificationDialog extends StatefulWidget {
  final int targetUserCount;
  final Future<void> Function(String type, String title, String? body) onSend;
  final AdminApiService? apiService;

  const AdminNotificationDialog({
    super.key,
    required this.targetUserCount,
    required this.onSend,
    this.apiService,
  });

  static Future<bool?> show(
    BuildContext context, {
    required int targetUserCount,
    required Future<void> Function(String type, String title, String? body) onSend,
    AdminApiService? apiService,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AdminNotificationDialog(
        targetUserCount: targetUserCount,
        onSend: onSend,
        apiService: apiService,
      ),
    );
  }

  @override
  State<AdminNotificationDialog> createState() => _AdminNotificationDialogState();
}

class _AdminNotificationDialogState extends State<AdminNotificationDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  late final AdminApiService _apiService;

  String _selectedType = 'system';
  bool _isLoading = false;
  String? _errorMessage;

  List<Map<String, String>> _notificationTypes = const [
    {'value': 'system', 'label': 'Hệ thống (system)'},
    {'value': 'reminder', 'label': 'Nhắc nhở học tập (reminder)'},
    {'value': 'other', 'label': 'Khác (other)'},
  ];

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? AdminApiService();
    _loadNotificationTypes();
  }

  Future<void> _loadNotificationTypes() async {
    final types = await _apiService.getNotificationTypes();
    if (mounted && types.isNotEmpty) {
      setState(() {
        _notificationTypes = types;
        if (!_notificationTypes.any((t) => t['value'] == _selectedType)) {
          _selectedType = _notificationTypes.first['value']!;
        }
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final title = _titleController.text.trim();
      final body = _bodyController.text.trim().isEmpty ? null : _bodyController.text.trim();

      await widget.onSend(_selectedType, title, body);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceAll("Exception: ", "");
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
      ),
      backgroundColor: Colors.white,
      elevation: 16,
      child: Container(
        width: 540,
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 32),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // 1. Tiêu đề hộp thoại & Số lượng tài khoản nhận
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7), // Amber 100
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.notifications_active_outlined,
                      color: Color(0xFFB45309), // Amber 700
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Gửi thông báo',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E2238),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Gửi thông báo đến ${widget.targetUserCount} tài khoản đã chọn',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // 2. Trường 1: Loại thông báo (type)
              const Text(
                'Loại thông báo (type)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
              ),
              const SizedBox(height: 8),
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedType,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF475569)),
                    items: _notificationTypes.map((item) {
                      return DropdownMenuItem<String>(
                        value: item['value'],
                        child: Text(
                          item['label']!,
                          style: const TextStyle(fontSize: 14.5, color: Color(0xFF1E2238)),
                        ),
                      );
                    }).toList(),
                    onChanged: _isLoading
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() => _selectedType = val);
                            }
                          },
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 3. Trường 2: Tiêu đề thông báo (title)
              const Text(
                'Tiêu đề thông báo *',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                maxLength: 255,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Nhập tiêu đề thông báo...',
                  hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Vui lòng nhập tiêu đề thông báo';
                  }
                  if (val.trim().length > 255) {
                    return 'Tiêu đề không được vượt quá 255 ký tự';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // 4. Trường 3: Nội dung chi tiết (body)
              const Text(
                'Nội dung chi tiết (tùy chọn)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _bodyController,
                maxLines: 4,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: 'Nhập nội dung chi tiết thông báo (nếu có)...',
                  hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // 5. Nút bấm hành động (Hủy | Gửi thông báo)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isLoading ? null : () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'Hủy',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706), // Amber 600
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.send_rounded, size: 18, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                'Gửi thông báo',
                                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
}
