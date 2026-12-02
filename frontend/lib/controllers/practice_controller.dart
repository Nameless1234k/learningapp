import 'package:flutter/material.dart';
import '../models/practice_model.dart';
import '../models/subject_model.dart';
import '../services/practice_service.dart';
import '../services/subject_service.dart';

// =========================================================================================
// [TÊN FILE: practice_controller.dart]
// [VỊ TRÍ]: lib/controllers/practice_controller.dart
// [MỤC ĐÍCH]: Bộ điều khiển trạng thái (Controller trong MVC) cho Tab Luyện tập.
// - Nạp danh sách đề thi và danh sách môn học trực tiếp từ Database qua API.
// - Lọc theo trạng thái làm bài (Tất cả / Đã làm / Chưa làm).
// - Lọc theo Môn học (Dropdown chọn môn học lấy từ DB) và Từ khóa tìm kiếm.
// =========================================================================================

enum PracticeFilter { all, completed, uncompleted }

class PracticeController extends ChangeNotifier {
  final PracticeService _service;
  final SubjectService _subjectService;
  bool _isDisposed = false;

  PracticeController({
    PracticeService? service,
    SubjectService? subjectService,
  })  : _service = service ?? PracticeService(),
        _subjectService = subjectService ?? SubjectService();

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

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  PracticeDashboardModel? _dashboardData;
  PracticeDashboardModel? get dashboardData => _dashboardData;

  List<SubjectItem> _subjects = [];
  List<SubjectItem> get subjects => _subjects;

  String? _selectedSubjectId; // null = Tất cả môn học
  String? get selectedSubjectId => _selectedSubjectId;

  String _searchKeyword = '';
  String get searchKeyword => _searchKeyword;

  PracticeFilter _currentFilter = PracticeFilter.all;
  PracticeFilter get currentFilter => _currentFilter;

  /// Lấy danh sách đề thi theo cả bộ lọc trạng thái, môn học và từ khóa tìm kiếm
  List<PracticeExamModel> get displayedExams {
    var list = _dashboardData?.exams ?? [];

    // 1. Lọc theo trạng thái Đã làm / Chưa làm
    switch (_currentFilter) {
      case PracticeFilter.completed:
        list = list.where((e) => e.isCompleted).toList();
        break;
      case PracticeFilter.uncompleted:
        list = list.where((e) => !e.isCompleted).toList();
        break;
      case PracticeFilter.all:
        break;
    }

    // 2. Lọc theo Môn học đã chọn trong Dropdown
    if (_selectedSubjectId != null && _selectedSubjectId!.isNotEmpty) {
      list = list.where((e) => e.subjectId == _selectedSubjectId).toList();
    }

    // 3. Lọc theo Từ khóa tìm kiếm (nếu có nhập)
    if (_searchKeyword.isNotEmpty) {
      list = list.where((e) {
        final titleMatch = e.title.toLowerCase().contains(_searchKeyword);
        final subjectMatch = e.subjectName.toLowerCase().contains(_searchKeyword);
        return titleMatch || subjectMatch;
      }).toList();
    }

    return list;
  }

  /// Nạp dữ liệu đề thi và môn học từ Database qua Backend
  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.getDashboard(),
        _subjectService.getSubjects(),
      ]);

      _dashboardData = results[0] as PracticeDashboardModel;
      final subjectData = results[1] as SubjectListModel;
      _subjects = subjectData.subjects;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Thay đổi bộ lọc môn học (Dropdown)
  void setSubjectFilter(String? subjectId) {
    if (_selectedSubjectId == subjectId) return;
    _selectedSubjectId = subjectId;
    notifyListeners();
  }

  /// Thay đổi từ khóa tìm kiếm
  void setSearchKeyword(String keyword) {
    final trimmed = keyword.trim().toLowerCase();
    if (_searchKeyword == trimmed) return;
    _searchKeyword = trimmed;
    notifyListeners();
  }

  /// Thay đổi bộ lọc trạng thái (Tất cả / Đã làm / Chưa làm)
  void setFilter(PracticeFilter filter) {
    if (_currentFilter == filter) return;
    _currentFilter = filter;
    notifyListeners();
  }

  /// Làm mới dữ liệu (Pull to refresh)
  Future<void> refresh() async {
    await loadDashboard();
  }
}
