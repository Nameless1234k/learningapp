import 'package:flutter/material.dart';
import '../controllers/practice_controller.dart';
import '../models/practice_model.dart';
import '../services/practice_service.dart';
import '../widgets/app_refresh_indicator.dart';
import '../widgets/notification_bell_icon.dart';
import '../widgets/practice_exam_card.dart';
import '../widgets/practice_featured_banner.dart';
import '../widgets/practice_filter_chips.dart';
import 'quiz_play_screen.dart';
import 'quiz_result_screen.dart';

// =========================================================================================
// [TÊN FILE: practice_screen.dart]
// [VỊ TRÍ]: lib/screens/practice_screen.dart
// [MỤC ĐÍCH]: Màn hình chính Tab Luyện tập (Screen 11, 12, 13).
// - Banner nổi bật "ĐỀ MỚI NHẤT".
// - Bộ lọc Môn học (Dropdown Menu lấy trực tiếp từ bảng Subject trong DB) & Ô tìm kiếm.
// - Bộ 3 nút lọc Chip: [Tất cả], [Đã làm], [Chưa làm].
// - Danh sách các bộ đề trắc nghiệm.
// =========================================================================================

class PracticeScreen extends StatefulWidget {
  final VoidCallback? onQuizCompleted;
  final PracticeService? practiceService;

  const PracticeScreen({
    super.key,
    this.onQuizCompleted,
    this.practiceService,
  });

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> with AutomaticKeepAliveClientMixin {
  late final PracticeController _controller;
  late final PracticeService _practiceService;
  final TextEditingController _searchController = TextEditingController();
  String? _loadingSolutionExamId;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _practiceService = widget.practiceService ?? PracticeService();
    _controller = PracticeController(service: _practiceService);
    _controller.loadDashboard();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // 1. THANH TIÊU ĐỀ
            Padding(
              padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 16.0, bottom: 8.0),
              child: SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Luyện tập',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B),
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Trắc nghiệm có giải thích',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF8E8E93),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const NotificationBellIcon(size: 42),
                  ],
                ),
              ),
            ),

            // 2. NỘI DUNG CHÍNH (Cuộn & Làm mới)
            Expanded(
              child: AppRefreshIndicator(
                onRefresh: () => _controller.refresh(),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    if (_controller.isLoading && _controller.dashboardData == null) {
                      return SingleChildScrollView(
                        physics: AppRefreshIndicator.alwaysScrollPhysics,
                        child: SizedBox(
                          height: 400,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                            ),
                          ),
                        ),
                      );
                    }

                    if (_controller.errorMessage != null && _controller.dashboardData == null) {
                      return SingleChildScrollView(
                        physics: AppRefreshIndicator.alwaysScrollPhysics,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
                                const SizedBox(height: 12),
                                Text(
                                  _controller.errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () => _controller.loadDashboard(),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF15193B),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Thử lại'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    final data = _controller.dashboardData;
                    final featured = data?.featuredExam;
                    final exams = _controller.displayedExams;

                    return SingleChildScrollView(
                      physics: AppRefreshIndicator.alwaysScrollPhysics,
                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // A. BANNER "ĐỀ MỚI NHẤT"
                          if (featured != null && _controller.searchKeyword.isEmpty && _controller.selectedSubjectId == null) ...[
                            PracticeFeaturedBanner(
                              exam: featured,
                              onStart: () => _openQuiz(featured.id),
                            ),
                            const SizedBox(height: 20),
                          ],

                          // B. BỘ LỌC THEO MÔN HỌC (Dropdown lấy trực tiếp từ Database) & TÌM KIẾM
                          Container(
                            padding: const EdgeInsets.all(14.0),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E293B) : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                                width: 1.2,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Nhãn Môn học
                                Row(
                                  children: [
                                    const Icon(Icons.school_rounded, size: 18, color: Color(0xFF2563EB)),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Chọn môn học',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E2238),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                // Dropdown chọn Môn học
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String?>(
                                      value: _controller.subjects.any((s) => s.id == _controller.selectedSubjectId)
                                          ? _controller.selectedSubjectId
                                          : null,
                                      isExpanded: true,
                                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                                      hint: const Text('Tất cả môn học'),
                                      items: [
                                        const DropdownMenuItem<String?>(
                                          value: null,
                                          child: Text(
                                            'Tất cả môn học',
                                            style: TextStyle(fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                        ..._controller.subjects.map((sub) {
                                          return DropdownMenuItem<String?>(
                                            value: sub.id,
                                            child: Text(
                                              sub.name,
                                              style: const TextStyle(fontWeight: FontWeight.w500),
                                            ),
                                          );
                                        }),
                                      ],
                                      onChanged: (val) {
                                        _controller.setSubjectFilter(val);
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // Ô tìm kiếm đề thi
                                TextField(
                                  controller: _searchController,
                                  onChanged: (val) => _controller.setSearchKeyword(val),
                                  decoration: InputDecoration(
                                    hintText: 'Tìm kiếm tên đề thi...',
                                    hintStyle: TextStyle(
                                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF94A3B8),
                                      fontSize: 13.5,
                                    ),
                                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                                    suffixIcon: _searchController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear_rounded, size: 18),
                                            onPressed: () {
                                              _searchController.clear();
                                              _controller.setSearchKeyword('');
                                            },
                                          )
                                        : null,
                                    filled: true,
                                    fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // C. THANH BỘ LỌC 3 NÚT CHIP: Tất cả | Đã làm | Chưa làm (Dùng Wrap chống tràn giao diện)
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 10,
                            children: [
                              Text(
                                'Danh sách đề thi (${exams.length})',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B),
                                ),
                              ),
                              PracticeFilterChips(
                                currentFilter: _controller.currentFilter,
                                onFilterChanged: (filter) => _controller.setFilter(filter),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // D. DANH SÁCH ĐỀ THI
                          if (exams.isEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 48.0),
                              child: Center(
                                child: Text(
                                  _controller.currentFilter == PracticeFilter.completed
                                      ? 'Bạn chưa hoàn thành bộ đề nào phù hợp.'
                                      : (_controller.currentFilter == PracticeFilter.uncompleted
                                          ? 'Bạn đã hoàn thành tất cả các đề thuộc môn này!'
                                          : 'Không tìm thấy bộ đề nào phù hợp với bộ lọc.'),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ] else ...[
                            ...exams.map((exam) => PracticeExamCard(
                              exam: exam,
                              onTap: () => _openQuiz(exam.id),
                              onViewSolution: () => _openSolution(exam),
                              isLoadingSolution: _loadingSolutionExamId == exam.id,
                            )),
                          ],
                          const SizedBox(height: 24),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mở màn hình làm bài thi trắc nghiệm
  Future<void> _openQuiz(String quizSetId) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => QuizPlayScreen(
          quizSetId: quizSetId,
          practiceService: _practiceService,
        ),
      ),
    );
    // Khi quay về trang Luyện tập: cập nhật giao diện ngay lập tức để hiển thị điểm cao nhất mới
    if (mounted) {
      _controller.refresh();
      if (submitted == true) {
        widget.onQuizCompleted?.call();
      }
    }
  }

  /// Mở trực tiếp phần lời giải của lần làm gần nhất cho đề đã hoàn thành
  Future<void> _openSolution(PracticeExamModel exam) async {
    if (_loadingSolutionExamId != null) return;
    setState(() => _loadingSolutionExamId = exam.id);

    try {
      final attempts = await _practiceService.getExamAttempts(exam.id);
      if (!mounted) return;

      if (attempts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa tìm thấy dữ liệu bài làm để xem lời giải.'),
          ),
        );
        return;
      }

      final latestReview = await _practiceService.getAttemptReview(attempts.first.attemptId);
      if (!mounted) return;

      final action = await Navigator.of(context).push<String?>(
        MaterialPageRoute(
          builder: (_) => QuizResultScreen(
            result: latestReview,
            quizSetId: exam.id,
            questions: latestReview.questions,
            userAnswers: latestReview.userAnswers,
            initialReviewMode: true,
            attempts: attempts,
            practiceService: _practiceService,
          ),
        ),
      );

      if (mounted && action == 'retake') {
        await _openQuiz(exam.id);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loadingSolutionExamId = null);
      }
    }
  }
}
