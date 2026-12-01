import 'package:flutter/foundation.dart';
import '../models/admin_exam_model.dart';
import '../models/admin_subject_model.dart';
import '../models/admin_lesson_model.dart';
import '../services/admin_api_service.dart';

class AdminExamController extends ChangeNotifier {
  final AdminApiService _apiService;
  bool _isDisposed = false;

  AdminExamController({AdminApiService? apiService})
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

  List<AdminExamModel> _exams = [];
  List<AdminSubjectModel> _subjects = [];
  List<AdminLessonModel> _lessons = [];
  final Set<String> _selectedExamIds = {};

  String? _selectedSubjectFilter;
  bool _isLoading = false;
  String? _errorMessage;

  List<AdminExamModel> get exams => _exams;
  List<AdminSubjectModel> get subjects => _subjects;
  List<AdminLessonModel> get lessons => _lessons;
  Set<String> get selectedExamIds => _selectedExamIds;
  String? get selectedSubjectFilter => _selectedSubjectFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalExamsCount => _exams.length;

  /// Tải dữ liệu ban đầu gồm Danh sách Đề thi, Môn học và Bài học
  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final subs = await _apiService.getSubjects();
      subs.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      _subjects = subs;

      final less = await _apiService.getLessons();
      _lessons = less;

      final examList = await _apiService.getExams(
        subjectId: _selectedSubjectFilter,
      );
      _exams = examList;
      _selectedExamIds.clear();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll("Exception: ", "");
      notifyListeners();
    }
  }

  /// Tải lại danh sách đề thi theo bộ lọc môn học và từ khóa tìm kiếm
  Future<void> reloadExams({String? keyword}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_subjects.isEmpty) {
        _subjects = await _apiService.getSubjects();
        _subjects.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      }
      if (_lessons.isEmpty) {
        _lessons = await _apiService.getLessons();
      }

      final examList = await _apiService.getExams(
        subjectId: _selectedSubjectFilter,
        keyword: keyword?.trim(),
      );
      _exams = examList;
      _selectedExamIds.clear();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll("Exception: ", "");
      notifyListeners();
    }
  }

  /// Thay đổi bộ lọc môn học
  void setSubjectFilter(String? subjectId, {String? currentKeyword}) {
    _selectedSubjectFilter = subjectId;
    reloadExams(keyword: currentKeyword);
  }

  /// Chọn / Bỏ chọn 1 đề thi
  void toggleItem(String id) {
    if (_selectedExamIds.contains(id)) {
      _selectedExamIds.remove(id);
    } else {
      _selectedExamIds.add(id);
    }
    notifyListeners();
  }

  /// Chọn tất cả / Bỏ chọn tất cả đề thi đang hiển thị
  void toggleSelectAll(bool? val) {
    if (val == true) {
      _selectedExamIds.addAll(_exams.map((e) => e.id));
    } else {
      _selectedExamIds.clear();
    }
    notifyListeners();
  }

  /// Lấy đúng 1 ID đề thi để sửa
  String getSingleSelectedIdForEdit() {
    if (_selectedExamIds.isEmpty) {
      throw Exception('Vui lòng chọn 1 đề thi để chỉnh sửa!');
    }
    if (_selectedExamIds.length > 1) {
      throw Exception(
        'Không thể sửa đồng thời nhiều đề thi! Bạn đang chọn ${_selectedExamIds.length} đề thi. Vui lòng chỉ chọn đúng 1 đề thi để sửa.',
      );
    }
    return _selectedExamIds.first;
  }

  /// Lấy chi tiết đề thi để đưa vào form Sửa
  Future<AdminExamDetailModel> getExamDetail(String id) async {
    return await _apiService.getExamDetail(id);
  }

  /// Tạo mới đề thi
  Future<void> createExam({
    required String title,
    required String subjectId,
    required int timeLimit,
    required List<QuestionModel> questions,
    String? currentKeyword,
  }) async {
    await _apiService.createExam(
      title: title,
      subjectId: subjectId,
      timeLimit: timeLimit,
      questions: questions,
    );
    await reloadExams(keyword: currentKeyword);
  }

  /// Cập nhật đề thi
  Future<void> updateExam({
    required String id,
    required String title,
    required String subjectId,
    required int timeLimit,
    required List<QuestionModel> questions,
    String? currentKeyword,
  }) async {
    await _apiService.updateExam(
      id: id,
      title: title,
      subjectId: subjectId,
      timeLimit: timeLimit,
      questions: questions,
    );
    await reloadExams(keyword: currentKeyword);
  }

  /// Xóa các đề thi đã chọn
  Future<void> deleteSelectedExams({String? currentKeyword}) async {
    if (_selectedExamIds.isEmpty) {
      throw Exception('Vui lòng chọn ít nhất 1 đề thi để xóa!');
    }

    if (_selectedExamIds.length == 1) {
      await _apiService.deleteExam(_selectedExamIds.first);
    } else {
      await _apiService.bulkDeleteExams(_selectedExamIds.toList());
    }
    await reloadExams(keyword: currentKeyword);
  }

  /// Lọc danh sách bài học theo môn học đã chọn
  List<AdminLessonModel> getLessonsForSubject(String? subjectId) {
    if (subjectId == null || subjectId.isEmpty) return [];
    return _lessons.where((l) => l.subjectId == subjectId).toList()
      ..sort((a, b) => a.lessonNo.compareTo(b.lessonNo));
  }
}
