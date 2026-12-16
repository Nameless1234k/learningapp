import 'package:flutter/foundation.dart';
import '../models/system_log_model.dart';
import '../services/admin_api_service.dart';

class AdminSystemLogController extends ChangeNotifier {
  final AdminApiService _apiService;
  bool _isDisposed = false;

  AdminSystemLogController({AdminApiService? apiService})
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

  List<SystemLogModel> _logs = [];
  SystemLogFiltersModel _filters = SystemLogFiltersModel.defaults();
  String _selectedModule = 'ALL';
  String _selectedAction = 'ALL';
  String _selectedRole = 'ALL';
  String _selectedStatus = 'ALL';
  String _keyword = '';
  int _page = 0;
  final int _size = 30;
  int _totalElements = 0;
  int _totalPages = 0;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  int _requestSeq = 0;
  String? _errorMessage;

  List<SystemLogModel> get logs => _logs;
  SystemLogFiltersModel get filters => _filters;
  String get selectedModule => _selectedModule;
  String get selectedAction => _selectedAction;
  String get selectedRole => _selectedRole;
  String get selectedStatus => _selectedStatus;
  String get keyword => _keyword;
  int get page => _page;
  int get size => _size;
  int get totalElements => _totalElements;
  int get totalPages => _totalPages;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get errorMessage => _errorMessage;

  bool get hasMore => (_page + 1) < _totalPages;

  Future<void> loadInitial() async {
    final seq = ++_requestSeq;
    _isLoading = true;
    _isLoadingMore = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final loadedFilters = await _apiService.getSystemLogFilters();
      if (seq != _requestSeq) return;
      _filters = loadedFilters;
      await _fetchPage(targetPage: 0, append: false, seq: seq);
    } catch (e) {
      if (seq != _requestSeq) return;
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> loadLogs({String? keyword, int? targetPage}) async {
    if (keyword != null) {
      _keyword = keyword;
    }
    final seq = ++_requestSeq;
    _isLoading = true;
    _isLoadingMore = false;
    _errorMessage = null;
    notifyListeners();

    try {
      await _fetchPage(targetPage: targetPage ?? 0, append: false, seq: seq);
    } catch (e) {
      if (seq != _requestSeq) return;
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  /// Tải thêm trang tiếp theo khi người dùng cuộn xuống cuối danh sách
  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !hasMore) return;
    final seq = _requestSeq;
    _isLoadingMore = true;
    notifyListeners();

    try {
      await _fetchPage(targetPage: _page + 1, append: true, seq: seq);
    } catch (_) {
      if (seq != _requestSeq) return;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> _fetchPage({
    required int targetPage,
    required bool append,
    required int seq,
  }) async {
    final result = await _apiService.getSystemLogs(
      keyword: _keyword,
      module: _selectedModule,
      action: _selectedAction,
      actorRole: _selectedRole,
      status: _selectedStatus,
      page: targetPage,
      size: _size,
    );
    if (seq != _requestSeq) return;
    _logs = append ? [..._logs, ...result.items] : result.items;
    _page = result.page;
    _totalElements = result.totalElements;
    _totalPages = result.totalPages;
    _isLoading = false;
    _isLoadingMore = false;
    notifyListeners();
  }

  void setModuleFilter(String value) {
    if (_selectedModule == value) return;
    _selectedModule = value;
    loadLogs(targetPage: 0);
  }

  void setActionFilter(String value) {
    if (_selectedAction == value) return;
    _selectedAction = value;
    loadLogs(targetPage: 0);
  }

  void setRoleFilter(String value) {
    if (_selectedRole == value) return;
    _selectedRole = value;
    loadLogs(targetPage: 0);
  }

  void setStatusFilter(String value) {
    if (_selectedStatus == value) return;
    _selectedStatus = value;
    loadLogs(targetPage: 0);
  }

  void resetFilters({bool reload = true}) {
    _selectedModule = 'ALL';
    _selectedAction = 'ALL';
    _selectedRole = 'ALL';
    _selectedStatus = 'ALL';
    _keyword = '';
    _page = 0;
    if (reload) {
      loadLogs(targetPage: 0);
    } else {
      _requestSeq++;
      notifyListeners();
    }
  }

  void setLogsForTest({
    required List<SystemLogModel> items,
    int page = 0,
    int totalElements = 0,
    int totalPages = 1,
  }) {
    _logs = items;
    _page = page;
    _totalElements = totalElements;
    _totalPages = totalPages;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }
}
