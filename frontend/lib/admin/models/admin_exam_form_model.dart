import 'package:flutter/material.dart';

// =========================================================================================
// [TÊN FILE: admin_exam_form_model.dart]
// [VỊ TRÍ]: lib/admin/models/admin_exam_form_model.dart
// [MỤC ĐÍCH]: Mô hình dữ liệu (Model) cho biểu mẫu thêm/sửa Đề thi (Admin Exam Form).
// - Quản lý trạng thái nhập liệu của từng câu hỏi và từng phương án lựa chọn (A, B, C, D).
// - Tách biệt hoàn toàn khỏi View theo đúng chuẩn kiến trúc MVC.
// =========================================================================================

/// Mô hình quản lý phương án trả lời trong form câu hỏi
class OptionFormItem {
  String? id;
  final String key; // A, B, C, D
  final TextEditingController contentController;
  bool isCorrect;

  OptionFormItem({
    this.id,
    required this.key,
    required this.contentController,
    this.isCorrect = false,
  });

  void dispose() {
    contentController.dispose();
  }
}

/// Mô hình quản lý câu hỏi trong form đề thi
class QuestionFormItem {
  String? id;
  String? selectedLessonId; // Null nếu "Không gắn bài" (mặc định)
  final TextEditingController contentController;
  final TextEditingController explanationController;
  final List<OptionFormItem> options;

  QuestionFormItem({
    this.id,
    this.selectedLessonId,
    required this.contentController,
    required this.explanationController,
    required this.options,
  });

  void dispose() {
    contentController.dispose();
    explanationController.dispose();
    for (final opt in options) {
      opt.dispose();
    }
  }
}
