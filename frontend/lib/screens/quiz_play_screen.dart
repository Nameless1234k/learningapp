import 'package:flutter/material.dart';
import '../controllers/quiz_play_controller.dart';
import '../models/practice_model.dart';
import '../services/practice_service.dart';
import 'quiz_result_screen.dart';

// =========================================================================================
// [TÊN FILE: quiz_play_screen.dart]
// [VỊ TRÍ]: lib/screens/quiz_play_screen.dart
// [MỤC ĐÍCH]: Màn hình Làm bài thi trắc nghiệm.
// - Điều hướng linh hoạt: Nút mũi tên Trước/Sau và Drawer mục lục trượt từ bên phải (3/4 màn hình).
// - Instant Feedback: Chạm chọn đáp án lập tức hiển thị Đúng/Sai.
// - Cắm cờ (Flag): Đánh dấu câu hỏi cần xem lại.
// - Mục lục câu hỏi hiển thị trạng thái màu: Xanh dương (Đã làm), Xám (Chưa làm), Đổi màu Text cắm cờ.
// =========================================================================================

class QuizPlayScreen extends StatefulWidget {
  final String quizSetId;
  final PracticeService? practiceService;

  const QuizPlayScreen({
    super.key,
    required this.quizSetId,
    this.practiceService,
  });

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  late final QuizPlayController _controller;
  bool _isAutoSubmitting = false;
  bool _isConfirmDialogOpen = false;
  bool _isNavigatingToResult = false;

  @override
  void initState() {
    super.initState();
    _controller = QuizPlayController(
      quizSetId: widget.quizSetId,
      service: widget.practiceService,
    );
    _controller.onTimeUp = _handleTimeUp;
    _controller.loadQuiz();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Thực hiện nộp bài, giữ nguyên màn hình và báo lỗi nếu mất kết nối
  Future<void> _submitAndNavigate() async {
    if (_controller.isSubmitting || _isNavigatingToResult) return;
    final res = await _controller.submitQuiz();
    if (!mounted) return;
    if (res == null) {
      final msg = _controller.submitErrorMessage ?? 'Nộp bài thất bại! Vui lòng kiểm tra kết nối mạng và thử lại.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.wifi_off_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    msg,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFDC2626),
            duration: const Duration(seconds: 4),
          ),
        );
      return;
    }

    final reviewQuestions = res.questions.isNotEmpty ? res.questions : _controller.questions;
    final reviewAnswers = res.userAnswers.isNotEmpty ? res.userAnswers : _controller.userAnswers;

    _isNavigatingToResult = true;
    final action = await Navigator.of(context).push<String?>(
      MaterialPageRoute(
        builder: (_) => QuizResultScreen(
          result: res,
          quizSetId: widget.quizSetId,
          questions: reviewQuestions,
          userAnswers: reviewAnswers,
          practiceService: widget.practiceService,
        ),
      ),
    );
    _isNavigatingToResult = false;
    if (!mounted) return;
    if (action == 'retake') {
      _isAutoSubmitting = false;
      _controller.restart();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  /// Tự động nộp bài khi bộ đếm ngược về 00:00 (Hết giờ)
  Future<void> _handleTimeUp() async {
    if (_isAutoSubmitting || !mounted) return;
    _isAutoSubmitting = true;

    if (_isConfirmDialogOpen) {
      Navigator.of(context).pop(false);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.alarm_off_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Hết giờ làm bài! Hệ thống đang tự động nộp bài và tổng kết điểm...',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: Color(0xFFEF4444),
        duration: Duration(seconds: 2),
      ),
    );

    try {
      await _submitAndNavigate();
    } finally {
      _isAutoSubmitting = false;
    }
  }

  /// Hộp thoại xác nhận khi người dùng bấm nộp bài
  Future<void> _confirmSubmit() async {
    if (_controller.isTimeUp) {
      await _submitAndNavigate();
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unanswered = _controller.totalQuestions - _controller.answeredCount;
    _isConfirmDialogOpen = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Xác nhận nộp bài?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          unanswered > 0
              ? 'Bạn còn $unanswered câu chưa trả lời. Bạn có chắc muốn nộp bài ngay?'
              : 'Bạn đã hoàn thành tất cả các câu hỏi. Bạn có chắc chắn muốn nộp bài và xem kết quả?',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              foregroundColor: isDark ? Colors.white : const Color(0xFF475569),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Làm tiếp', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? const Color(0xFF2563EB) : const Color(0xFF15193B),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Nộp bài'),
          ),
        ],
      ),
    );
    _isConfirmDialogOpen = false;

    if (confirmed == true && mounted) {
      await _submitAndNavigate();
    }
  }

  /// Hộp thoại xác nhận khi người dùng bấm nút [✕] để thoát
  Future<bool> _onWillPop() async {
    if (_controller.questions.isEmpty || _controller.errorMessage != null) {
      return true;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Dừng bài luyện tập?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Tiến độ làm bài hiện tại sẽ không được lưu nếu bạn thoát ra bây giờ.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              foregroundColor: isDark ? Colors.white : const Color(0xFF475569),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Làm tiếp', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Thoát'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) {
          final shouldPop = await _onWillPop();
          if (shouldPop && context.mounted) {
            Navigator.of(context).pop();
          }
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        endDrawer: _buildRightDrawer(context, isDark, screenWidth),
        body: SafeArea(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              if (_controller.isLoading) {
                return Center(
                  child: CircularProgressIndicator(
                    color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                  ),
                );
              }

              if (_controller.errorMessage != null && _controller.quizData == null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline_rounded, size: 54, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          _controller.errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Quay lại'),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              onPressed: () => _controller.loadQuiz(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isDark ? const Color(0xFF2563EB) : const Color(0xFF15193B),
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Thử lại'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }

              final question = _controller.currentQuestion;
              if (question == null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.quiz_outlined,
                          size: 54,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Đề thi này hiện chưa có câu hỏi nào.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark ? const Color(0xFF2563EB) : const Color(0xFF15193B),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Quay lại'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final isFlagged = _controller.isFlagged(question.id);

              return Column(
                children: [
                  // 1. THANH TIÊU ĐỀ: [X] + Progress + Cờ (Flag) + Menu (Mục lục)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            // Nút [X] thoát
                            InkWell(
                              onTap: () async {
                                final shouldPop = await _onWillPop();
                                if (shouldPop && context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: isDark ? Colors.white : const Color(0xFF15193B),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Thanh tiến độ Linear Progress
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: _controller.progress,
                                  minHeight: 6,
                                  backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Số thứ tự tiến độ: 1/30
                            Text(
                              '${_controller.currentIndex + 1}/${_controller.totalQuestions}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Nút Cắm cờ (Flag)
                            IconButton(
                              onPressed: () => _controller.toggleFlag(question.id),
                              tooltip: isFlagged ? 'Bỏ cắm cờ' : 'Cắm cờ xem lại',
                              icon: Icon(
                                isFlagged ? Icons.flag_rounded : Icons.outlined_flag_rounded,
                                color: isFlagged ? const Color(0xFFF59E0B) : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                                size: 24,
                              ),
                            ),

                            // Nút Menu mở Right Drawer (Mục lục 3/4 màn hình)
                            Builder(
                              builder: (drawerContext) => IconButton(
                                onPressed: () {
                                  Scaffold.of(drawerContext).openEndDrawer();
                                },
                                tooltip: 'Mục lục câu hỏi',
                                icon: Icon(
                                  Icons.grid_view_rounded,
                                  color: isDark ? Colors.white : const Color(0xFF15193B),
                                  size: 24,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // BỘ ĐẾM NGƯỢC THỜI GIAN
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                            decoration: BoxDecoration(
                              color: _controller.remainingSeconds <= 60
                                  ? (isDark ? const Color(0xFF451A03) : const Color(0xFFFEF2F2))
                                  : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _controller.remainingSeconds <= 60
                                    ? const Color(0xFFEF4444)
                                    : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.alarm_rounded,
                                  size: 15,
                                  color: _controller.remainingSeconds <= 60
                                      ? const Color(0xFFEF4444)
                                      : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _controller.formattedRemainingTime,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: _controller.remainingSeconds <= 60
                                        ? const Color(0xFFEF4444)
                                        : (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. KHU VỰC CUỘN: CÂU HỎI & 4 LỰA CHỌN
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Câu ${_controller.currentIndex + 1}:',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                              if (isFlagged) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.flag_rounded, size: 13, color: Color(0xFFD97706)),
                                      SizedBox(width: 4),
                                      Text(
                                        'Đã cắm cờ',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFFD97706),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Tiêu đề câu hỏi
                          Text(
                            question.content,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              height: 1.35,
                              color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Danh sách các lựa chọn A, B, C, D
                          ...question.options.map((option) {
                            return _buildOptionItem(context, option, isDark);
                          }),
                        ],
                      ),
                    ),
                  ),

                  // 3. THANH ĐIỀU HƯỚNG DƯỚI ĐÁY: [← Trước] + [Nộp bài] + [Sau →]
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : Colors.white,
                      border: Border(
                        top: BorderSide(
                          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        // Nút Câu trước (Mũi tên Trái) - Phối màu chuẩn App
                        SizedBox(
                          height: 48,
                          width: 48,
                          child: IconButton(
                            onPressed: _controller.isFirstQuestion ? null : _controller.previousQuestion,
                            tooltip: 'Câu trước',
                            style: IconButton.styleFrom(
                              backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFF15193B),
                              foregroundColor: isDark ? const Color(0xFF38BDF8) : Colors.white,
                              disabledBackgroundColor: isDark
                                  ? const Color(0xFF1E293B).withValues(alpha: 0.5)
                                  : const Color(0xFFF1F5F9),
                              disabledForegroundColor:
                                  isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Nút Nộp bài ở giữa (vẫn cho phép bấm lại nếu vừa hết giờ nhưng nộp lỗi mạng)
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              onPressed: !_controller.isSubmitting ? _confirmSubmit : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isDark ? const Color(0xFF2563EB) : const Color(0xFF15193B),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: _controller.isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : const Text(
                                      'Nộp bài',
                                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Nút Câu sau (Mũi tên Phải) - Phối màu chuẩn App
                        SizedBox(
                          height: 48,
                          width: 48,
                          child: IconButton(
                            onPressed: _controller.isLastQuestion ? null : _controller.nextQuestion,
                            tooltip: 'Câu sau',
                            style: IconButton.styleFrom(
                              backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFF15193B),
                              foregroundColor: isDark ? const Color(0xFF38BDF8) : Colors.white,
                              disabledBackgroundColor: isDark
                                  ? const Color(0xFF1E293B).withValues(alpha: 0.5)
                                  : const Color(0xFFF1F5F9),
                              disabledForegroundColor:
                                  isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Mục lục câu hỏi: Right Drawer chiếm 3/4 chiều rộng màn hình
  Widget _buildRightDrawer(BuildContext context, bool isDark, double screenWidth) {
    return Drawer(
      width: screenWidth * 0.75,
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      child: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final questions = _controller.questions;
            final answeredCount = _controller.answeredCount;
            final flaggedCount = _controller.flaggedQuestionIds.length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Drawer
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Mục lục câu hỏi',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Đã làm: $answeredCount/${questions.length} câu • Cắm cờ: $flaggedCount',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Chú thích màu sắc (Legend)
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          _buildLegendItem(
                            color: const Color(0xFF15193B),
                            label: 'Đã làm',
                            isDark: isDark,
                          ),
                          _buildLegendItem(
                            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                            label: 'Chưa làm',
                            isDark: isDark,
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          _buildLegendItem(
                            color: Colors.transparent,
                            textColor: const Color(0xFFD97706),
                            label: 'Cắm cờ',
                            isDark: isDark,
                            icon: Icons.flag_rounded,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Lưới (Grid) các câu hỏi
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16.0),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.0,
                    ),
                    itemCount: questions.length,
                    itemBuilder: (context, index) {
                      final q = questions[index];
                      final isAnswered = _controller.isQuestionAnswered(q.id);
                      final isFlagged = _controller.isFlagged(q.id);
                      final isCurrent = _controller.currentIndex == index;

                      // Quy tắc màu sắc:
                      // - Câu đã làm: Nền xanh dương đậm (Color(0xFF15193B)) ở sáng, xanh dương nổi bật (0xFF2563EB) ở tối
                      // - Câu chưa làm: Nền xám nhạt (Color(0xFFF1F5F9))
                      // - Câu cắm cờ: Tương phản cao, sắc nét, không bị mờ/nhòe (Chữ hổ phách đậm trên nền sáng, vàng kem trên nền tối)
                      final bgColor = isAnswered
                          ? (isDark ? const Color(0xFF2563EB) : const Color(0xFF15193B))
                          : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9));

                      final textColor = isFlagged
                          ? (isAnswered
                              ? const Color(0xFFFDE68A) // Vàng kem tương phản cực cao trên nền xanh đậm
                              : const Color(0xFFB45309)) // Hổ phách đậm tương phản cao trên nền xám, rất sắc nét, không bị nhòe
                          : (isAnswered
                              ? Colors.white
                              : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF1E2238)));

                      return InkWell(
                        onTap: () {
                          _controller.goToQuestion(index);
                          Navigator.of(context).pop(); // Đóng Drawer
                        },
                        customBorder: const CircleBorder(),
                        child: Container(
                          decoration: BoxDecoration(
                            color: bgColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isCurrent
                                  ? const Color(0xFF2563EB)
                                  : (isFlagged ? const Color(0xFFD97706) : Colors.transparent),
                              width: isCurrent ? 2.5 : (isFlagged ? 1.8 : 1.0),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 16.5, // Tăng kích thước số to hơn, rõ nét
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                ),
                              ),
                              if (isFlagged)
                                const Positioned(
                                  top: 4,
                                  right: 5,
                                  child: Icon(
                                    Icons.flag_rounded,
                                    size: 11,
                                    color: Color(0xFFD97706),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required bool isDark,
    Color? textColor,
    BoxBorder? border,
    IconData? icon,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: textColor ?? const Color(0xFFD97706)),
          const SizedBox(width: 4),
        ] else ...[
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: border,
            ),
          ),
          const SizedBox(width: 5),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor ?? (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
          ),
        ),
      ],
    );
  }

  /// Widget biểu diễn 1 lựa chọn A, B, C, D: Đổi màu xác nhận đã chọn (Tuyệt đối không hiển thị đúng/sai khi đang làm)
  Widget _buildOptionItem(BuildContext context, PracticeOptionModel option, bool isDark) {
    final isSelected = _controller.selectedOption?.id == option.id;

    // Màu sắc theo trạng thái "Đã chọn" (Primary Theme) hoặc "Chưa chọn":
    final primaryColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B);
    final borderColor = isSelected
        ? primaryColor
        : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1));

    final backgroundColor = isSelected
        ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF))
        : (isDark ? const Color(0xFF0F172A) : Colors.white);

    final circleColor = isSelected
        ? primaryColor
        : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9));

    final circleTextColor = isSelected
        ? (isDark ? const Color(0xFF0F172A) : Colors.white)
        : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B));

    final contentColor = isSelected
        ? (isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B))
        : (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E2238));

    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: InkWell(
        onTap: () => _controller.selectOption(option),
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: isSelected ? 2.0 : 1.2),
          ),
          child: Row(
            children: [
              // Vòng tròn chứa Option Key (A, B, C, D)
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: circleColor,
                ),
                alignment: Alignment.center,
                child: Text(
                  option.optionKey,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: circleTextColor,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Nội dung đáp án
              Expanded(
                child: Text(
                  option.content,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    height: 1.3,
                    color: contentColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
