import 'package:flutter/material.dart';
import '../models/admin_exam_form_model.dart';
import '../models/admin_exam_model.dart';
import '../models/admin_lesson_model.dart';
import '../models/admin_subject_model.dart';

// =========================================================================================
// [TÊN FILE: admin_exam_form_controller.dart]
// [VỊ TRÍ]: lib/admin/controllers/admin_exam_form_controller.dart
// [MỤC ĐÍCH]: Controller (Pattern MVC) điều phối toàn bộ nghiệp vụ và state của Form Đề thi:
// - Quản lý TextEditingController cho Tên đề thi, Thời gian làm bài, Câu hỏi và Đáp án.
// - Xử lý thêm/xóa câu hỏi, chọn đáp án đúng, chọn bài học liên quan.
// - Mặc định "Không gắn bài" (selectedLessonId = null) cho tất cả các câu hỏi mới tạo.
// - Xử lý logic tăng/giảm thời gian làm bài.
// - Kiểm tra tính hợp lệ toàn diện (Validation) trước khi lưu.
// - Chuyển đổi dữ liệu form sang danh sách QuestionModel và gọi callback lưu.
// =========================================================================================

class AdminExamFormController extends ChangeNotifier {
  final AdminExamDetailModel? initialExam;
  final List<AdminSubjectModel> subjects;
  final List<AdminLessonModel> lessons;

  late final TextEditingController titleController;
  late final TextEditingController timeLimitController;
  final FocusNode timeLimitFocusNode = FocusNode();

  String? _selectedSubjectId;
  final List<QuestionFormItem> _questions = [];
  bool _isLoading = false;
  String? _errorMessage;

  AdminExamFormController({
    this.initialExam,
    required this.subjects,
    required this.lessons,
  }) {
    _init();
  }

  bool get isEdit => initialExam != null;
  String? get selectedSubjectId => _selectedSubjectId;
  List<QuestionFormItem> get questions => _questions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _init() {
    titleController = TextEditingController(text: initialExam?.title ?? '');
    // Khi thêm mới: để trống không chữ mờ; khi sửa: nạp giá trị cũ
    timeLimitController = TextEditingController(
      text: initialExam != null ? initialExam!.timeLimit.toString() : '',
    );

    _selectedSubjectId = initialExam?.subjectId;
    if ((_selectedSubjectId == null ||
            _selectedSubjectId!.isEmpty ||
            !subjects.any((s) => s.id == _selectedSubjectId)) &&
        subjects.isNotEmpty) {
      _selectedSubjectId = subjects.first.id;
    }

    if (initialExam != null && initialExam!.questions.isNotEmpty) {
      for (final q in initialExam!.questions) {
        final optItems = <OptionFormItem>[];
        for (final k in ['A', 'B', 'C', 'D']) {
          final matched = q.options.firstWhere(
            (o) => o.optionKey.toUpperCase() == k,
            orElse: () => QuestionOptionModel(optionKey: k, content: '', isCorrect: false),
          );
          optItems.add(OptionFormItem(
            id: matched.id,
            key: k,
            contentController: TextEditingController(text: matched.content),
            isCorrect: matched.isCorrect,
          ));
        }

        _questions.add(QuestionFormItem(
          id: q.id,
          selectedLessonId: q.lessonId,
          contentController: TextEditingController(text: q.content),
          explanationController: TextEditingController(text: q.explanation ?? ''),
          options: optItems,
        ));
      }
    } else {
      // Khi mở lên mặc định có 1 câu hỏi, và mặc định là "Không gắn bài" (null)
      addEmptyQuestion();
    }
  }

  /// Tăng thời gian làm bài thêm 1 phút
  void incrementTimeLimit() {
    final current = int.tryParse(timeLimitController.text.trim()) ?? 0;
    final next = (current + 1).toString();
    timeLimitController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    timeLimitFocusNode.requestFocus();
    notifyListeners();
  }

  /// Giảm thời gian làm bài đi 1 phút (tối thiểu là 1)
  void decrementTimeLimit() {
    final current = int.tryParse(timeLimitController.text.trim()) ?? 0;
    if (current > 1) {
      final next = (current - 1).toString();
      timeLimitController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
      timeLimitFocusNode.requestFocus();
      notifyListeners();
    }
  }

  /// Khi người dùng đổi môn học
  void onSubjectChanged(String? newSubjectId) {
    _selectedSubjectId = newSubjectId;
    final newLessons = getLessonsForCurrentSubject();
    for (final q in _questions) {
      // Nếu bài học đã chọn trước đó không còn thuộc môn học mới, đưa về null ("Không gắn bài")
      if (q.selectedLessonId != null && !newLessons.any((l) => l.id == q.selectedLessonId)) {
        q.selectedLessonId = null;
      }
    }
    notifyListeners();
  }

  /// Thêm 1 câu hỏi trống mới (mặc định luôn là "Không gắn bài")
  void addEmptyQuestion() {
    final optItems = ['A', 'B', 'C', 'D'].map((k) {
      return OptionFormItem(
        key: k,
        contentController: TextEditingController(),
        isCorrect: false,
      );
    }).toList();

    _questions.add(QuestionFormItem(
      selectedLessonId: null, // Mặc định: Không gắn bài
      contentController: TextEditingController(),
      explanationController: TextEditingController(),
      options: optItems,
    ));
    notifyListeners();
  }

  /// Xóa câu hỏi tại vị trí chỉ định
  void removeQuestion(int index) {
    if (_questions.length <= 1) {
      throw Exception('Đề thi phải có ít nhất 1 câu hỏi!');
    }
    final removed = _questions.removeAt(index);
    removed.dispose();
    notifyListeners();
  }

  /// Đánh dấu phương án đúng duy nhất cho 1 câu hỏi
  void setCorrectOption(int questionIndex, String optionKey) {
    if (questionIndex < 0 || questionIndex >= _questions.length) return;
    final q = _questions[questionIndex];
    for (final opt in q.options) {
      opt.isCorrect = (opt.key == optionKey);
    }
    notifyListeners();
  }

  /// Gắn/bỏ bài học liên quan cho câu hỏi
  void setQuestionLesson(int questionIndex, String? lessonId) {
    if (questionIndex < 0 || questionIndex >= _questions.length) return;
    _questions[questionIndex].selectedLessonId = lessonId;
    notifyListeners();
  }

  /// Lấy danh sách bài học thuộc môn học đang được chọn
  List<AdminLessonModel> getLessonsForCurrentSubject() {
    if (_selectedSubjectId == null) return [];
    return lessons.where((l) => l.subjectId == _selectedSubjectId).toList()
      ..sort((a, b) => a.lessonNo.compareTo(b.lessonNo));
  }

  /// Chuẩn hóa tiêu đề bài học hiển thị trong Dropdown
  String cleanLessonTitle(AdminLessonModel l) {
    final clean = l.title.replaceFirst(RegExp(r'^Bài\s*\d+\s*[:.\-]?\s*', caseSensitive: false), '').trim();
    return clean.isEmpty ? 'Bài ${l.lessonNo}' : 'Bài ${l.lessonNo}: $clean';
  }

  /// Kiểm tra tính hợp lệ toàn diện của dữ liệu form đề thi
  /// Trả về null nếu hợp lệ, trả về chuỗi thông báo lỗi nếu không hợp lệ
  String? validate() {
    final title = titleController.text.trim();
    if (title.isEmpty) {
      return 'Vui lòng nhập tên đề thi!';
    }

    if (_selectedSubjectId == null || _selectedSubjectId!.isEmpty) {
      return 'Vui lòng chọn môn học!';
    }

    final timeLimitStr = timeLimitController.text.trim();
    final timeLimit = int.tryParse(timeLimitStr);
    if (timeLimit == null || timeLimit <= 0) {
      return 'Vui lòng nhập thời gian làm bài hợp lệ (phút > 0)!';
    }

    if (_questions.isEmpty) {
      return 'Đề thi phải có ít nhất 1 câu hỏi!';
    }

    for (int i = 0; i < _questions.length; i++) {
      final q = _questions[i];
      final orderNum = i + 1;

      if (q.contentController.text.trim().isEmpty) {
        return 'Vui lòng nhập nội dung cho Câu $orderNum!';
      }

      for (final opt in q.options) {
        if (opt.contentController.text.trim().isEmpty) {
          return 'Câu $orderNum chưa nhập đủ nội dung đáp án ${opt.key}!';
        }
      }

      final correctCount = q.options.where((opt) => opt.isCorrect).length;
      if (correctCount == 0) {
        return 'Câu $orderNum chưa được chọn đáp án đúng! Vui lòng tích chọn 1 đáp án đúng.';
      }
      if (correctCount > 1) {
        return 'Câu $orderNum chỉ được có đúng 1 đáp án chính xác!';
      }
    }

    return null;
  }

  /// Chuyển đổi dữ liệu form sang danh sách QuestionModel theo DTO chuẩn
  List<QuestionModel> buildQuestionModels() {
    return _questions.asMap().entries.map((entry) {
      final idx = entry.key;
      final qItem = entry.value;

      final exp = qItem.explanationController.text.trim();
      return QuestionModel(
        id: qItem.id,
        lessonId: qItem.selectedLessonId,
        content: qItem.contentController.text.trim(),
        explanation: exp.isNotEmpty ? exp : null,
        order: idx + 1,
        options: qItem.options.map((opt) {
          return QuestionOptionModel(
            id: opt.id,
            optionKey: opt.key,
            content: opt.contentController.text.trim(),
            isCorrect: opt.isCorrect,
          );
        }).toList(),
      );
    }).toList();
  }

  /// Tiến hành lưu dữ liệu
  Future<void> submit({
    required Future<void> Function({
      required String title,
      required String subjectId,
      required int timeLimit,
      required List<QuestionModel> questions,
    }) onSave,
  }) async {
    final validationError = validate();
    if (validationError != null) {
      throw Exception(validationError);
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final timeLimit = int.parse(timeLimitController.text.trim());
      final questionModels = buildQuestionModels();

      await onSave(
        title: titleController.text.trim(),
        subjectId: _selectedSubjectId!,
        timeLimit: timeLimit,
        questions: questionModels,
      );
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll("Exception: ", "");
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    timeLimitController.dispose();
    timeLimitFocusNode.dispose();
    for (final q in _questions) {
      q.dispose();
    }
    super.dispose();
  }
}
