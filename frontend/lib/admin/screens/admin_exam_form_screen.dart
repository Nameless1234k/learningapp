import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/admin_exam_form_controller.dart';
import '../models/admin_exam_form_model.dart';
import '../models/admin_exam_model.dart';
import '../models/admin_lesson_model.dart';
import '../models/admin_subject_model.dart';

// =========================================================================================
// [TÊN FILE: admin_exam_form_screen.dart]
// [VỊ TRÍ]: lib/admin/screens/admin_exam_form_screen.dart
// [MỤC ĐÍCH]: Màn hình Thêm / Sửa Đề thi (View trong mô hình MVC).
// - Toàn bộ logic nghiệp vụ, quản lý form state, validation, chuyển đổi model
//   được đưa sang AdminExamFormController.
// - File này chỉ giữ lại phần hiển thị giao diện thuần túy (View).
// - "Câu hỏi liên quan đến": không nằm trong khung, không có icon, mặc định là "Không gắn bài".
// =========================================================================================

class AdminExamFormScreen extends StatefulWidget {
  final AdminExamDetailModel? initialExam;
  final List<AdminSubjectModel> subjects;
  final List<AdminLessonModel> lessons;
  final Future<void> Function({
    required String title,
    required String subjectId,
    required int timeLimit,
    required List<QuestionModel> questions,
  }) onSave;

  const AdminExamFormScreen({
    super.key,
    this.initialExam,
    required this.subjects,
    required this.lessons,
    required this.onSave,
  });

  static Future<bool?> open(
    BuildContext context, {
    AdminExamDetailModel? initialExam,
    required List<AdminSubjectModel> subjects,
    required List<AdminLessonModel> lessons,
    required Future<void> Function({
      required String title,
      required String subjectId,
      required int timeLimit,
      required List<QuestionModel> questions,
    }) onSave,
  }) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminExamFormScreen(
          initialExam: initialExam,
          subjects: subjects,
          lessons: lessons,
          onSave: onSave,
        ),
      ),
    );
  }

  @override
  State<AdminExamFormScreen> createState() => _AdminExamFormScreenState();
}

class _AdminExamFormScreenState extends State<AdminExamFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AdminExamFormController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AdminExamFormController(
      initialExam: widget.initialExam,
      subjects: widget.subjects,
      lessons: widget.lessons,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Hiển thị thông báo dạng SnackBar nổi từ dưới màn hình lên
  void _showToast(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.warning_amber_rounded : Icons.check_circle_outline,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _submit() async {
    // 1. Kiểm tra validation phía giao diện (các ô trống)
    if (!_formKey.currentState!.validate()) return;

    // 2. Chuyển cho Controller xử lý validation nghiệp vụ và gọi lưu
    try {
      await _controller.submit(onSave: widget.onSave);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final lessonsOfSub = _controller.getLessonsForCurrentSubject();
        final isEdit = _controller.isEdit;
        final questions = _controller.questions;
        final isLoading = _controller.isLoading;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(70),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1.5)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEdit ? 'Sửa đề thi' : 'Thêm đề thi',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E2238),
                      letterSpacing: -0.5,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Color(0xFF1E2238), size: 26),
                    tooltip: 'Đóng trang',
                  ),
                ],
              ),
            ),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: Scrollbar(
                thumbVisibility: true,
                child: SingleChildScrollView(
                  padding: MediaQuery.sizeOf(context).width < 700
                      ? const EdgeInsets.fromLTRB(16, 20, 16, 32)
                      : const EdgeInsets.fromLTRB(48, 28, 80, 48),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Tên đề thi
                          const Text(
                            'Tên đề thi',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _controller.titleController,
                            decoration: InputDecoration(
                              hintText: 'Nhập tên đề thi....',
                              hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                              ),
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2),
                              ),
                              errorStyle: const TextStyle(
                                color: Color(0xFFDC2626),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) return 'Vui lòng nhập tên đề thi';
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          // 2. Hàng Môn học + Thời gian làm bài + Số câu hỏi (tự chuyển dọc khi thu hẹp/phóng to)
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final subjectField = Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Môn học',
                                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<String>(
                                    initialValue: _controller.selectedSubjectId,
                                    isExpanded: true,
                                    decoration: InputDecoration(
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                                      ),
                                      errorBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
                                      ),
                                      focusedErrorBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2),
                                      ),
                                      errorStyle: const TextStyle(
                                        color: Color(0xFFDC2626),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null || val.isEmpty) return 'Vui lòng chọn môn học';
                                      return null;
                                    },
                                    items: widget.subjects.map((s) {
                                      return DropdownMenuItem<String>(
                                        value: s.id,
                                        child: Text(s.name, overflow: TextOverflow.ellipsis),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      _controller.onSubjectChanged(val);
                                    },
                                  ),
                                ],
                              );

                              final timeField = Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Thời gian làm bài (phút)',
                                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _controller.timeLimitController,
                                    focusNode: _controller.timeLimitFocusNode,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    decoration: InputDecoration(
                                      hintText: 'Nhập số phút (VD: 45)',
                                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                                      ),
                                      errorBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
                                      ),
                                      focusedErrorBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2),
                                      ),
                                      errorStyle: const TextStyle(
                                        color: Color(0xFFDC2626),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      // Nút mũi tên tăng giảm số phút chuẩn type=number HTML
                                      suffixIcon: Container(
                                        width: 36,
                                        height: 44,
                                        margin: const EdgeInsets.only(right: 6),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            InkWell(
                                              canRequestFocus: false,
                                              onTap: _controller.incrementTimeLimit,
                                              borderRadius: BorderRadius.circular(4),
                                              child: const Icon(
                                                Icons.keyboard_arrow_up,
                                                size: 20,
                                                color: Color(0xFF475569),
                                              ),
                                            ),
                                            InkWell(
                                              canRequestFocus: false,
                                              onTap: _controller.decrementTimeLimit,
                                              borderRadius: BorderRadius.circular(4),
                                              child: const Icon(
                                                Icons.keyboard_arrow_down,
                                                size: 20,
                                                color: Color(0xFF475569),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) return 'Vui lòng nhập số phút';
                                      final n = int.tryParse(val.trim());
                                      if (n == null || n <= 0) return 'Thời gian làm bài phải > 0 phút';
                                      return null;
                                    },
                                  ),
                                ],
                              );

                              if (constraints.maxWidth < 540) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    subjectField,
                                    const SizedBox(height: 16),
                                    timeField,
                                  ],
                                );
                              }

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 3, child: subjectField),
                                  const SizedBox(width: 24),
                                  Expanded(flex: 2, child: timeField),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),

                          // Hiển thị bộ đếm: "X câu hỏi"
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${questions.length} câu hỏi',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Divider(color: Color(0xFFE2E8F0), thickness: 1.2),
                          const SizedBox(height: 20),

                          // Danh sách các câu hỏi
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: questions.length,
                            separatorBuilder: (context, index) => const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Divider(color: Color(0xFFE2E8F0), thickness: 1.2),
                            ),
                            itemBuilder: (context, qIndex) {
                              final qItem = questions[qIndex];
                              return _buildQuestionCard(qIndex, qItem, lessonsOfSub);
                            },
                          ),

                          const SizedBox(height: 24),

                          // Nút: + Thêm câu hỏi
                          Align(
                            alignment: Alignment.centerRight,
                            child: InkWell(
                              onTap: _controller.addEmptyQuestion,
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.add, size: 20, color: Color(0xFF1E2238)),
                                    SizedBox(width: 8),
                                    Text(
                                      'Thêm câu hỏi',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1E2238),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 32),
                          const Divider(color: Color(0xFFE2E8F0), thickness: 1.2),
                          const SizedBox(height: 24),

                          // Chân màn hình: Hủy + Lưu
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: isLoading ? null : () => Navigator.of(context).pop(),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF1E2238),
                                  side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text('Hủy', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
                              ),
                              const SizedBox(width: 16),
                              ElevatedButton(
                                onPressed: isLoading ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1E2238),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: isLoading
                                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : const Text('Lưu', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuestionCard(int qIndex, QuestionFormItem qItem, List<AdminLessonModel> lessonsOfSub) {
    return Column(
      key: ValueKey(qItem),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hàng trên dùng Wrap để chống tràn layout (RenderFlex overflow) trên màn hình hẹp
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 10,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  'Câu ${qIndex + 1}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E2238),
                  ),
                ),
                const Text(
                  'Liên quan đến',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
                _LessonDropdown(
                  selectedLessonId: qItem.selectedLessonId,
                  lessons: lessonsOfSub,
                  cleanLessonTitle: _controller.cleanLessonTitle,
                  onChanged: (val) {
                    _controller.setQuestionLesson(qIndex, val);
                  },
                ),
              ],
            ),

            // Nút icon thùng rác đỏ xóa câu hỏi
            IconButton(
              onPressed: () {
                FocusScope.of(context).unfocus(); // Hủy focus bàn phím trước khi xóa để tránh lỗi TextInput
                try {
                  _controller.removeQuestion(qIndex);
                } catch (e) {
                  _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
                }
              },
              tooltip: 'Xóa câu này',
              icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444), size: 24),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Textarea: Nhập nội dung câu hỏi
        TextFormField(
          key: ValueKey('content_${qItem.hashCode}'),
          controller: qItem.contentController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Nhập nội dung câu hỏi....',
            hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14.5),
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2),
            ),
            errorStyle: const TextStyle(
              color: Color(0xFFDC2626),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          validator: (val) {
            if (val == null || val.trim().isEmpty) return 'Vui lòng nhập nội dung cho Câu ${qIndex + 1}';
            return null;
          },
        ),
        const SizedBox(height: 16),

        // 4 Phương án A, B, C, D
        ...qItem.options.map((opt) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                // Radio button tròn chọn đáp án đúng
                InkWell(
                  onTap: () {
                    _controller.setCorrectOption(qIndex, opt.key);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: opt.isCorrect ? const Color(0xFF1E2238) : const Color(0xFF94A3B8),
                          width: 2,
                        ),
                      ),
                      child: opt.isCorrect
                          ? Center(
                              child: Container(
                                width: 11,
                                height: 11,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF1E2238),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Nhãn A., B., C., D.
                Text(
                  '${opt.key}.',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E2238),
                  ),
                ),
                const SizedBox(width: 12),

                // TextField nhập nội dung đáp án
                Expanded(
                  child: TextFormField(
                    controller: opt.contentController,
                    decoration: InputDecoration(
                      hintText: 'Đáp án ${opt.key}',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2),
                      ),
                      errorStyle: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Nhập đáp án ${opt.key}';
                      return null;
                    },
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 6),
        // Ô nhập Lời giải thích / Chú thích cho đáp án (Vùng nhập liệu rộng hơn câu hỏi: maxLines 5)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 10.0),
              child: Icon(Icons.lightbulb_outline_rounded, color: Color(0xFFF59E0B), size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                key: ValueKey('explanation_${qItem.hashCode}'),
                controller: qItem.explanationController,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: 'Lời giải thích / Chú thích cho đáp án (để trống nếu không có)',
                  labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13.5, fontWeight: FontWeight.w500),
                  hintText: 'Nhập giải thích chi tiết...',
                  hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// Widget Dropdown chọn bài học với hiệu ứng hover sạch đẹp, mặc định hiển thị "Không gắn bài"
class _LessonDropdown extends StatefulWidget {
  final String? selectedLessonId;
  final List<AdminLessonModel> lessons;
  final String Function(AdminLessonModel) cleanLessonTitle;
  final ValueChanged<String?> onChanged;

  const _LessonDropdown({
    required this.selectedLessonId,
    required this.lessons,
    required this.cleanLessonTitle,
    required this.onChanged,
  });

  @override
  State<_LessonDropdown> createState() => _LessonDropdownState();
}

class _LessonDropdownState extends State<_LessonDropdown> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final currentId = widget.selectedLessonId != null &&
            widget.lessons.any((l) => l.id == widget.selectedLessonId)
        ? widget.selectedLessonId
        : null;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Container(
        height: 40,
        constraints: BoxConstraints(
          minWidth: math.min(200.0, MediaQuery.sizeOf(context).width - 48),
          maxWidth: math.min(360.0, MediaQuery.sizeOf(context).width - 48),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: _isHovered ? const Color(0xFFF8FAFC) : Colors.white,
          border: Border.all(
            color: _isHovered ? const Color(0xFF94A3B8) : const Color(0xFFCBD5E1),
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String?>(
            value: currentId,
            focusColor: Colors.transparent,
            dropdownColor: Colors.white,
            borderRadius: BorderRadius.circular(8),
            isExpanded: true,
            hint: const Text(
              'Không gắn bài',
              style: TextStyle(
                fontSize: 13.5,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
            icon: const Icon(Icons.keyboard_arrow_down, size: 20, color: Color(0xFF64748B)),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text(
                  'Không gắn bài',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              ...widget.lessons.map((l) {
                return DropdownMenuItem<String?>(
                  value: l.id,
                  child: Text(
                    widget.cleanLessonTitle(l),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E2238),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }),
            ],
            onChanged: widget.onChanged,
          ),
        ),
      ),
    );
  }
}
