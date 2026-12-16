import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/admin_document_model.dart';
import '../models/admin_lesson_model.dart';
import '../models/admin_subject_model.dart';
import '../services/admin_api_service.dart';

// =========================================================================================
// [TÊN FILE: admin_document_controller.dart]
// [VỊ TRÍ]: lib/admin/controllers/admin_document_controller.dart
// [MỤC ĐÍCH]: Controller quản lý State và Logic nghiệp vụ Quản trị tài liệu (Bài học & Môn học).
// - Kế thừa ChangeNotifier phát thông báo tự động tới View (AdminDocumentScreen).
// - Quản lý việc chuyển tab, lọc môn học, đa cấp sắp xếp, tính toán kích thước file MB,
//   và các tác vụ CRUD (Thêm, Sửa, Xóa).
// =========================================================================================

class AdminDocumentController extends ChangeNotifier {
  final AdminApiService _apiService;
  bool _isDisposed = false;

  AdminDocumentController({AdminApiService? apiService})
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

  int _selectedSubTab = 0; // 0 = Bài học, 1 = Môn học, 2 = Tài liệu PDF
  List<AdminLessonModel> _lessons = [];
  List<AdminSubjectModel> _subjects = [];
  List<AdminDocumentModel> _documents = [];
  final Set<String> _selectedItemIds = {};

  String? _selectedSubjectFilter;
  bool _isLoading = false;
  String? _errorMessage;
  final Map<String, double> _fileSizesCache = {};

  int get selectedSubTab => _selectedSubTab;
  bool get isLessonTab => _selectedSubTab == 0;
  bool get isSubjectTab => _selectedSubTab == 1;
  bool get isDocumentTab => _selectedSubTab == 2;
  List<AdminLessonModel> get lessons => _lessons;
  List<AdminSubjectModel> get subjects => _subjects;
  List<AdminDocumentModel> get documents => _documents;
  Set<String> get selectedItemIds => _selectedItemIds;
  String? get selectedSubjectFilter => _selectedSubjectFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Map<String, double> get fileSizesCache => _fileSizesCache;

  void sortSubjects(List<AdminSubjectModel> list) {
    list.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
  }

  void sortLessons(List<AdminLessonModel> list, List<AdminSubjectModel> subs) {
    final subIndexMap = <String, int>{};
    for (int i = 0; i < subs.length; i++) {
      subIndexMap[subs[i].id] = i;
    }
    list.sort((a, b) {
      final idxA = subIndexMap[a.subjectId] ?? 9999;
      final idxB = subIndexMap[b.subjectId] ?? 9999;
      if (idxA != idxB) {
        return idxA.compareTo(idxB);
      }
      return a.lessonNo.compareTo(b.lessonNo);
    });
  }

  /// Sắp xếp danh sách tài liệu PDF theo ngày tạo tăng dần (tạo sớm nhất lên đầu)
  void sortDocuments(List<AdminDocumentModel> list) {
    list.sort((a, b) {
      final dateA = DateTime.tryParse(a.createdAt.trim());
      final dateB = DateTime.tryParse(b.createdAt.trim());
      if (dateA != null && dateB != null) {
        final cmp = dateA.compareTo(dateB);
        if (cmp != 0) return cmp;
      } else {
        final cmp = a.createdAt.compareTo(b.createdAt);
        if (cmp != 0) return cmp;
      }
      return a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase());
    });
  }

  /// Lọc danh sách tài liệu PDF có sẵn theo môn học đã chọn
  List<AdminDocumentModel> getDocumentsForSubject(String? subjectId) {
    if (subjectId == null || subjectId.isEmpty) return [];
    return _documents.where((d) => d.subjectId == subjectId).toList();
  }

  /// Lọc danh sách bài học thuộc môn học đã chọn (đã sắp theo số bài)
  List<AdminLessonModel> getLessonsForSubject(String? subjectId) {
    if (subjectId == null || subjectId.isEmpty) return [];
    final matched = _lessons.where((l) => l.subjectId == subjectId).toList();
    matched.sort((a, b) => a.lessonNo.compareTo(b.lessonNo));
    return matched;
  }

  Future<void> fetchMissingFileSizes(List<AdminLessonModel> lessons) async {
    for (final lesson in lessons) {
      if (lesson.fileSizeMb != null) {
        _fileSizesCache[lesson.id] = lesson.fileSizeMb!;
        continue;
      }
      if (lesson.fileName == null ||
          lesson.fileName!.trim().isEmpty ||
          lesson.fileName == 'Chưa có file') {
        continue;
      }
      if (_fileSizesCache.containsKey(lesson.id)) continue;

      String fileUrl = _apiService.getDocumentFileUrl(
        documentId: lesson.documentId,
        filePath: lesson.filePath,
      );
      if (fileUrl.isEmpty) continue;

      http.head(Uri.parse(fileUrl)).then((res) {
        if (res.statusCode == 200) {
          final len = res.headers['content-length'];
          if (len != null) {
            final bytes = int.tryParse(len);
            if (bytes != null) {
              final mb = (bytes / (1024 * 1024) * 10).round() / 10;
              _fileSizesCache[lesson.id] = mb;
              notifyListeners();
            }
          }
        }
      }).catchError((_) {});
    }
  }

  /// Tải toàn bộ dữ liệu ban đầu gồm Môn học, Bài học và Tài liệu PDF
  Future<void> loadAllData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final subs = await _apiService.getSubjects();
      sortSubjects(subs);
      final less = await _apiService.getLessons();
      sortLessons(less, subs);
      final docs = await _apiService.getDocuments();
      sortDocuments(docs);

      _subjects = subs;
      _lessons = less;
      _documents = docs;
      _isLoading = false;
      _selectedItemIds.clear();
      notifyListeners();

      fetchMissingFileSizes(less);
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll("Exception: ", "");
      notifyListeners();
    }
  }

  /// Làm mới dữ liệu theo Tab hiện tại và từ khóa tìm kiếm
  Future<void> reloadCurrentTab({String? keyword}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_selectedSubTab == 0) {
        if (_subjects.isEmpty) {
          _subjects = await _apiService.getSubjects();
          sortSubjects(_subjects);
        }
        final less = await _apiService.getLessons(
          subjectId: _selectedSubjectFilter,
          keyword: keyword?.trim(),
        );
        sortLessons(less, _subjects);
        final docs = await _apiService.getDocuments();
        sortDocuments(docs);
        _lessons = less;
        _documents = docs;
        _isLoading = false;
        _selectedItemIds.clear();
        notifyListeners();

        fetchMissingFileSizes(less);
      } else if (_selectedSubTab == 1) {
        final subs = await _apiService.getSubjects(keyword: keyword?.trim());
        sortSubjects(subs);
        _subjects = subs;
        _isLoading = false;
        _selectedItemIds.clear();
        notifyListeners();
      } else {
        if (_subjects.isEmpty) {
          _subjects = await _apiService.getSubjects();
          sortSubjects(_subjects);
        }
        final docs = await _apiService.getDocuments(
          subjectId: _selectedSubjectFilter,
          keyword: keyword?.trim(),
        );
        sortDocuments(docs);
        final less = await _apiService.getLessons();
        sortLessons(less, _subjects);
        _documents = docs;
        _lessons = less;
        _isLoading = false;
        _selectedItemIds.clear();
        notifyListeners();
      }
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll("Exception: ", "");
      notifyListeners();
    }
  }

  /// Chuyển đổi giữa 2 tab: 0 (Bài học) và 1 (Môn học)
  void setSubTab(int index, {String? currentKeyword}) {
    if (_selectedSubTab == index) return;
    _selectedSubTab = index;
    _selectedItemIds.clear();
    reloadCurrentTab(keyword: currentKeyword);
  }

  /// Thay đổi bộ lọc môn học
  void setSubjectFilter(String? filter, {String? currentKeyword}) {
    _selectedSubjectFilter = filter;
    reloadCurrentTab(keyword: currentKeyword);
  }

  /// Chọn / Bỏ chọn 1 mục
  void toggleItem(String id) {
    if (_selectedItemIds.contains(id)) {
      _selectedItemIds.remove(id);
    } else {
      _selectedItemIds.add(id);
    }
    notifyListeners();
  }

  /// Chọn tất cả / Bỏ chọn tất cả mục trong tab hiện tại
  void toggleSelectAll(bool? val) {
    if (val == true) {
      if (_selectedSubTab == 0) {
        _selectedItemIds.addAll(_lessons.map((l) => l.id));
      } else if (_selectedSubTab == 1) {
        _selectedItemIds.addAll(_subjects.map((s) => s.id));
      } else {
        _selectedItemIds.addAll(_documents.map((d) => d.id));
      }
    } else {
      _selectedItemIds.clear();
    }
    notifyListeners();
  }

  /// Kiểm tra và lấy ra duy nhất 1 ID được chọn để chỉnh sửa.
  /// - Nếu không chọn mục nào: ném Exception yêu cầu chọn 1 mục.
  /// - Nếu chọn từ 2 mục trở lên: ném Exception không cho phép sửa đồng thời.
  String getSingleSelectedIdForEdit() {
    if (_selectedItemIds.isEmpty) {
      throw Exception('Vui lòng chọn 1 mục để thực hiện chỉnh sửa!');
    }
    if (_selectedItemIds.length > 1) {
      throw Exception(
        'Không thể sửa đồng thời nhiều mục! Bạn đang chọn ${_selectedItemIds.length} mục. Vui lòng chỉ chọn đúng 1 mục để sửa.',
      );
    }
    return _selectedItemIds.first;
  }

  /// Tạo bài học mới
  Future<void> createLesson({
    required String title,
    required String subjectId,
    required int lessonNo,
    String? selectedDocumentId,
    List<int>? fileBytes,
    String? fileName,
    String? currentKeyword,
  }) async {
    final created = await _apiService.createLesson(
      title: title,
      subjectId: subjectId,
      lessonNo: lessonNo,
      fileBytes: fileBytes,
      fileName: fileName,
    );
    if (fileBytes == null &&
        selectedDocumentId != null &&
        selectedDocumentId.isNotEmpty) {
      await _apiService.attachLessonDocument(created.id, selectedDocumentId);
    }
    await reloadCurrentTab(keyword: currentKeyword);
  }

  /// Cập nhật bài học
  Future<void> updateLesson({
    required String id,
    required String title,
    required String subjectId,
    required int lessonNo,
    String? selectedDocumentId,
    List<int>? fileBytes,
    String? fileName,
    bool removeFile = false,
    String? currentKeyword,
  }) async {
    final updated = await _apiService.updateLesson(
      id: id,
      title: title,
      subjectId: subjectId,
      lessonNo: lessonNo,
      fileBytes: fileBytes,
      fileName: fileName,
      removeFile: removeFile,
    );
    if (fileBytes == null &&
        !removeFile &&
        selectedDocumentId != null &&
        selectedDocumentId.isNotEmpty &&
        selectedDocumentId != updated.documentId) {
      await _apiService.attachLessonDocument(id, selectedDocumentId);
    }
    await reloadCurrentTab(keyword: currentKeyword);
  }

  /// Tạo môn học mới
  Future<void> createSubject({
    required String code,
    required String name,
    required int displayOrder,
    String? currentKeyword,
  }) async {
    await _apiService.createSubject(code, name, displayOrder);
    await reloadCurrentTab(keyword: currentKeyword);
  }

  /// Cập nhật môn học
  Future<void> updateSubject({
    required String id,
    required String code,
    required String name,
    required int displayOrder,
    String? currentKeyword,
  }) async {
    await _apiService.updateSubject(id, code, name, displayOrder);
    await reloadCurrentTab(keyword: currentKeyword);
  }

  /// Tạo tài liệu PDF mới và gắn vào các bài học đã chọn (nếu có)
  Future<void> createDocument({
    required String subjectId,
    required List<int> fileBytes,
    required String fileName,
    String? customFileName,
    List<String> selectedLessonIds = const [],
    String? currentKeyword,
  }) async {
    final savedDoc = await _apiService.createDocument(
      subjectId: subjectId,
      fileBytes: fileBytes,
      fileName: fileName,
      customFileName: customFileName,
    );
    for (final lessonId in selectedLessonIds) {
      await _apiService.attachLessonDocument(lessonId, savedDoc.id);
    }
    await reloadCurrentTab(keyword: currentKeyword);
  }

  /// Cập nhật tài liệu PDF và đồng bộ danh sách bài học gắn với tài liệu đó
  Future<void> updateDocument({
    required String id,
    String? subjectId,
    String? customFileName,
    List<int>? fileBytes,
    String? fileName,
    List<String>? selectedLessonIds,
    String? currentKeyword,
  }) async {
    final savedDoc = await _apiService.updateDocument(
      id: id,
      subjectId: subjectId,
      customFileName: customFileName,
      fileBytes: fileBytes,
      fileName: fileName,
    );
    if (selectedLessonIds != null) {
      final previousIds = _lessons
          .where((l) => l.documentId == id)
          .map((l) => l.id)
          .toSet();
      final targetIds = selectedLessonIds.toSet();

      for (final lessonId in targetIds.difference(previousIds)) {
        await _apiService.attachLessonDocument(lessonId, savedDoc.id);
      }
      for (final lessonId in previousIds.difference(targetIds)) {
        await _apiService.attachLessonDocument(lessonId, null);
      }
    }
    await reloadCurrentTab(keyword: currentKeyword);
  }

  /// Xóa các mục đã chọn trong tab hiện tại
  Future<void> deleteSelectedItems({String? currentKeyword}) async {
    if (_selectedItemIds.isEmpty) return;

    final idsToDelete = _selectedItemIds.toList();
    for (final id in idsToDelete) {
      if (_selectedSubTab == 0) {
        await _apiService.deleteLesson(id);
      } else if (_selectedSubTab == 1) {
        await _apiService.deleteSubject(id);
      } else {
        await _apiService.deleteDocument(id);
      }
    }
    await reloadCurrentTab(keyword: currentKeyword);
  }
}
