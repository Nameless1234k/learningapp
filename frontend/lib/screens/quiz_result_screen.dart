import 'package:flutter/material.dart';
import '../models/practice_model.dart';
import '../services/practice_service.dart';

// =========================================================================================
// [TÊN FILE: quiz_result_screen.dart]
// [VỊ TRÍ]: lib/screens/quiz_result_screen.dart
// [MỤC ĐÍCH]: Màn hình Tổng kết Kết quả làm bài thi & Chế độ Xem lời giải chi tiết.
// - Hiển thị Điểm số, Thời gian làm bài và 3 nút: "Xem lời giải", "Làm lại", "Quay về trang luyện tập".
// - Hỗ trợ chuyển xem lại các lần làm bài trước đó (nếu mở từ nút "Lời giải" trên thẻ đề).
// - Chế độ Xem lời giải:
//   + Hiển thị lại câu hỏi, đáp án đúng (Xanh lá), đáp án người dùng chọn sai (Màu Cam).
//   + Khung "Giải thích & chú thích" và "Trích dẫn" đặt kề sát dưới câu hỏi.
// =========================================================================================

class QuizResultScreen extends StatefulWidget {
  final QuizResultModel result;
  final String quizSetId;
  final List<PracticeQuestionModel> questions;
  final Map<String, String?> userAnswers;
  final bool initialReviewMode;
  final List<QuizAttemptSummaryModel> attempts;
  final PracticeService? practiceService;

  const QuizResultScreen({
    super.key,
    required this.result,
    required this.quizSetId,
    this.questions = const [],
    this.userAnswers = const {},
    this.initialReviewMode = false,
    this.attempts = const [],
    this.practiceService,
  });

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  late bool _isReviewMode;
  int _reviewIndex = 0;
  late QuizResultModel _currentResult;
  late List<PracticeQuestionModel> _currentQuestions;
  late Map<String, String?> _currentUserAnswers;
  late final PracticeService _practiceService;
  bool _isSwitchingAttempt = false;

  @override
  void initState() {
    super.initState();
    _isReviewMode = widget.initialReviewMode;
    _currentResult = widget.result;
    _currentQuestions = widget.questions.isNotEmpty ? widget.questions : widget.result.questions;
    _currentUserAnswers = widget.userAnswers.isNotEmpty ? widget.userAnswers : widget.result.userAnswers;
    _practiceService = widget.practiceService ?? PracticeService();
  }

  String _formatDuration(int? seconds) {
    if (seconds == null || seconds < 0) return '';
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _formatAttemptDate(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m $h:$min';
  }

  Future<void> _showAttemptsPicker(bool isDark) async {
    if (widget.attempts.length <= 1 || _isSwitchingAttempt) return;

    final selected = await showModalBottomSheet<QuizAttemptSummaryModel>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Chọn lần làm bài (${widget.attempts.length} lần)',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF15193B),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.attempts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final att = widget.attempts[idx];
                    final isCurrent = att.attemptId == _currentResult.attemptId;
                    final timeText = _formatDuration(att.timeSpentSeconds);
                    final dateText = _formatAttemptDate(att.submittedAt);
                    final attemptNumber = widget.attempts.length - idx;
                    return InkWell(
                      onTap: () => Navigator.of(ctx).pop(att),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? (isDark ? const Color(0xFF0F172A) : const Color(0xFFEFF6FF))
                              : (isDark ? const Color(0xFF0F172A).withValues(alpha: 0.4) : const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCurrent
                                ? (isDark ? const Color(0xFF38BDF8) : const Color(0xFF2563EB))
                                : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                            width: isCurrent ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Lần $attemptNumber${idx == 0 ? ' (Mới nhất)' : ''}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? Colors.white : const Color(0xFF15193B),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Đúng ${att.correctCount}/${att.totalQuestions} câu'
                                    '${timeText.isNotEmpty ? ' • $timeText' : ''}'
                                    '${dateText.isNotEmpty ? ' • $dateText' : ''}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${att.score} điểm',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                              ),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF2563EB),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null || selected.attemptId == _currentResult.attemptId || !mounted) {
      return;
    }

    setState(() => _isSwitchingAttempt = true);
    try {
      final review = await _practiceService.getAttemptReview(selected.attemptId);
      if (!mounted) return;
      setState(() {
        _currentResult = review;
        _currentQuestions = review.questions;
        _currentUserAnswers = review.userAnswers;
        _reviewIndex = 0;
      });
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
        setState(() => _isSwitchingAttempt = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (_isReviewMode && !widget.initialReviewMode) {
            setState(() => _isReviewMode = false);
          } else {
            Navigator.of(context).pop('back');
          }
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        endDrawer: _isReviewMode ? _buildReviewDrawer(context, isDark, screenWidth) : null,
        body: SafeArea(
          child: _isSwitchingAttempt
              ? Center(
                  child: CircularProgressIndicator(
                    color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                  ),
                )
              : (_isReviewMode
                  ? _buildReviewView(context, isDark)
                  : _buildScoreView(context, isDark)),
        ),
      ),
    );
  }

  // =========================================================================================
  // VIEW 1: MÀN HÌNH ĐIỂM SỐ
  // =========================================================================================
  Widget _buildScoreView(BuildContext context, bool isDark) {
    final durationText = _formatDuration(_currentResult.timeSpentSeconds);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
      child: Column(
        children: [
          if (widget.attempts.length > 1)
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => _showAttemptsPicker(isDark),
                icon: const Icon(Icons.history_rounded, size: 17),
                label: Text('Lịch sử (${widget.attempts.length} lần)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                  side: BorderSide(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

          const Spacer(flex: 3),

          // 1. Chữ nhỏ: "kết quả"
          Text(
            'kết quả',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),

          // 2. Điểm số trung tâm
          Text(
            '${_currentResult.score}',
            style: TextStyle(
              fontSize: 84,
              fontWeight: FontWeight.w800,
              color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B),
              height: 1.0,
              letterSpacing: -1.5,
            ),
          ),
          const SizedBox(height: 24),

          // 3. Thống kê chi tiết
          Text(
            _currentResult.summaryText.isNotEmpty
                ? _currentResult.summaryText
                : 'Đúng ${_currentResult.correctCount}/${_currentResult.totalQuestions} câu · ${_currentResult.quizTitle}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          if (durationText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 15,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Thời gian làm bài: $durationText',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const Spacer(flex: 4),

          // 4. NÚT 1: "Xem lời giải" (Mở chế độ review)
          if (_currentQuestions.isNotEmpty) ...[
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _isReviewMode = true;
                    _reviewIndex = 0;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? const Color(0xFF2563EB) : const Color(0xFF15193B),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.menu_book_rounded, size: 20),
                label: const Text(
                  'Xem lời giải',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 5. NÚT 2: "Làm lại"
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop('retake');
              },
              style: OutlinedButton.styleFrom(
                backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.transparent,
                foregroundColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                side: BorderSide(
                  color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.replay_rounded, size: 20),
              label: const Text(
                'Làm lại',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 6. NÚT 3: "Quay về trang luyện tập"
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop('back');
              },
              style: OutlinedButton.styleFrom(
                backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.transparent,
                foregroundColor: isDark ? Colors.white : const Color(0xFF15193B),
                side: BorderSide(
                  color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: Icon(
                Icons.assignment_turned_in_outlined,
                size: 20,
                color: isDark ? Colors.white : const Color(0xFF15193B),
              ),
              label: const Text(
                'Quay về trang luyện tập',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // =========================================================================================
  // VIEW 2: CHẾ ĐỘ XEM LỜI GIẢI CHI TIẾT
  // =========================================================================================
  Widget _buildReviewView(BuildContext context, bool isDark) {
    if (_currentQuestions.isEmpty || _reviewIndex >= _currentQuestions.length) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Không có dữ liệu câu hỏi để xem lại.'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop('back'),
              child: const Text('Quay lại'),
            ),
          ],
        ),
      );
    }

    final question = _currentQuestions[_reviewIndex];
    final selectedOptionId = _currentUserAnswers[question.id];

    return Column(
      children: [
        // 1. Header: Nút Quay lại + Tiêu đề + Lịch sử các lần làm (nếu có) + Icon Mục lục
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  if (widget.initialReviewMode) {
                    Navigator.of(context).pop('back');
                  } else {
                    setState(() => _isReviewMode = false);
                  }
                },
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: widget.initialReviewMode ? 'Quay về trang luyện tập' : 'Về điểm số',
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Xem lời giải chi tiết',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Câu ${_reviewIndex + 1}/${_currentQuestions.length} • ${_currentResult.score} điểm',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.attempts.length > 1)
                IconButton(
                  onPressed: () => _showAttemptsPicker(isDark),
                  tooltip: 'Chọn lần làm khác',
                  icon: Icon(
                    Icons.history_rounded,
                    color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                    size: 22,
                  ),
                ),
              // Nút mở Drawer Mục lục
              Builder(
                builder: (drawerCtx) => IconButton(
                  onPressed: () => Scaffold.of(drawerCtx).openEndDrawer(),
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
        ),
        const Divider(height: 1),

        // 2. Nội dung chi tiết câu hỏi & đáp án & giải thích
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Số câu (Đã xóa các nhãn badge "Chính xác", "Chưa đúng", "Chưa làm")
                Text(
                  'Câu ${_reviewIndex + 1}:',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(height: 8),

                // Nội dung câu hỏi
                Text(
                  question.content,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                    color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B),
                  ),
                ),
                const SizedBox(height: 20),

                // Danh sách đáp án (Đúng: Xanh lá, Chọn sai: Màu Cam - Đã xóa nhãn text thừa)
                ...question.options.map((opt) {
                  return _buildReviewOptionItem(opt, selectedOptionId, isDark);
                }),

                const SizedBox(height: 16),

                // KHU VỰC "GIẢI THÍCH & CHÚ THÍCH"
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.lightbulb_rounded, color: Color(0xFFD97706), size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Giải thích & chú thích:',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        (question.explanation != null && question.explanation!.trim().isNotEmpty)
                            ? question.explanation!
                            : 'Chưa có lời giải thích cho câu hỏi này.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: isDark ? const Color(0xFFF1F5F9) : const Color(0xFF334155),
                          fontStyle: (question.explanation == null || question.explanation!.trim().isEmpty)
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      ),
                    ],
                  ),
                ),

                // KHU VỰC "TRÍCH DẪN" (KỀ SÁT DƯỚI GIẢI THÍCH)
                if (question.lessonTitle != null && question.lessonTitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFBFDBFE),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2.0),
                          child: Icon(Icons.menu_book_rounded, size: 18, color: Color(0xFF2563EB)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Trích dẫn:',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                question.lessonTitle!,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFFF1F5F9) : const Color(0xFF1E2238),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),

        // 3. Thanh chuyển câu dưới đáy (Trước / Xem điểm số / Sau)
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Mũi tên Trước (Phối màu đồng bộ với App)
              SizedBox(
                height: 52,
                width: 52,
                child: IconButton(
                  onPressed: _reviewIndex > 0 ? () => setState(() => _reviewIndex--) : null,
                  tooltip: 'Câu trước',
                  style: IconButton.styleFrom(
                    backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFF15193B),
                    foregroundColor: isDark ? const Color(0xFF38BDF8) : Colors.white,
                    disabledBackgroundColor: isDark ? const Color(0xFF1E293B).withValues(alpha: 0.5) : const Color(0xFFF1F5F9),
                    disabledForegroundColor: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                ),
              ),

              // Nút "Xem điểm số": Chiều cao tăng lên (52), chiều ngang hẹp lại gọn gàng (142px)
              SizedBox(
                height: 52,
                width: 142,
                child: OutlinedButton(
                  onPressed: () => setState(() => _isReviewMode = false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? Colors.white : const Color(0xFF15193B),
                    side: BorderSide(
                      color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'Xem điểm số',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              // Mũi tên Sau (Phối màu đồng bộ với App)
              SizedBox(
                height: 52,
                width: 52,
                child: IconButton(
                  onPressed: _reviewIndex < _currentQuestions.length - 1
                      ? () => setState(() => _reviewIndex++)
                      : null,
                  tooltip: 'Câu sau',
                  style: IconButton.styleFrom(
                    backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFF15193B),
                    foregroundColor: isDark ? const Color(0xFF38BDF8) : Colors.white,
                    disabledBackgroundColor: isDark ? const Color(0xFF1E293B).withValues(alpha: 0.5) : const Color(0xFFF1F5F9),
                    disabledForegroundColor: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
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
  }

  /// Widget biểu diễn đáp án trong chế độ Xem lời giải
  /// - Đáp án đúng: Viền & Icon màu Xanh lá
  /// - Đáp án người dùng chọn sai: Đổi sang màu Cam (Orange)
  /// - Đã xóa toàn bộ nhãn chữ thừa: "Bạn đã chọn (Đúng)", "Bạn đã chọn (Sai)", "Đáp án đúng"
  Widget _buildReviewOptionItem(
    PracticeOptionModel option,
    String? selectedOptionId,
    bool isDark,
  ) {
    final isUserSelected = option.id == selectedOptionId;
    final isCorrect = option.isCorrect;

    Color borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    Color backgroundColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    Color circleColor = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    Widget statusIcon = Text(
      option.optionKey,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
      ),
    );

    if (isCorrect) {
      // Đáp án đúng luôn hiển thị màu xanh lá
      borderColor = const Color(0xFF16A34A);
      backgroundColor = isDark ? const Color(0xFF052E16) : const Color(0xFFF0FDF4);
      circleColor = const Color(0xFF16A34A);
      statusIcon = const Icon(Icons.check_rounded, color: Colors.white, size: 18);
    } else if (isUserSelected) {
      // Người dùng chọn phương án sai -> ĐỔI THÀNH MÀU CAM (ORANGE)
      borderColor = const Color(0xFFEA580C);
      backgroundColor = isDark ? const Color(0xFF431407) : const Color(0xFFFFF7ED);
      circleColor = const Color(0xFFEA580C);
      statusIcon = const Icon(Icons.close_rounded, color: Colors.white, size: 18);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: (isCorrect || isUserSelected) ? 1.8 : 1.0),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: circleColor,
              ),
              alignment: Alignment.center,
              child: statusIcon,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                option.content,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E2238),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mục lục Right Drawer cho chế độ Xem lời giải (Hiển thị các ô dạng hình tròn)
  Widget _buildReviewDrawer(BuildContext context, bool isDark, double screenWidth) {
    return Drawer(
      width: screenWidth * 0.75,
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Mục lục lời giải',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Chú thích màu sắc (Đúng / Sai / Chưa làm)
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _buildReviewLegendItem(const Color(0xFF16A34A), 'Đúng', isDark),
                      _buildReviewLegendItem(const Color(0xFFEA580C), 'Sai', isDark),
                      _buildReviewLegendItem(
                        isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        'Chưa làm',
                        isDark,
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16.0),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.0,
                ),
                itemCount: _currentQuestions.length,
                itemBuilder: (context, index) {
                  final q = _currentQuestions[index];
                  final selectedOptId = _currentUserAnswers[q.id];
                  final isCurrent = _reviewIndex == index;

                  Color bgColor;
                  Color textColor;

                  if (selectedOptId == null) {
                    // Câu chưa làm hiển thị màu xám
                    bgColor = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
                    textColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
                  } else {
                    final selectedOpt = q.options.cast<PracticeOptionModel?>().firstWhere(
                          (o) => o?.id == selectedOptId,
                          orElse: () => null,
                        );
                    if (selectedOpt?.isCorrect == true) {
                      bgColor = const Color(0xFF16A34A); // Xanh lá nếu đúng
                      textColor = Colors.white;
                    } else {
                      bgColor = const Color(0xFFEA580C); // Màu Cam nếu chọn sai
                      textColor = Colors.white;
                    }
                  }

                  return InkWell(
                    onTap: () {
                      setState(() => _reviewIndex = index);
                      Navigator.of(context).pop(); // Đóng Drawer
                    },
                    customBorder: const CircleBorder(),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bgColor,
                        shape: BoxShape.circle, // Dạng hình tròn
                        border: Border.all(
                          color: isCurrent ? const Color(0xFF2563EB) : Colors.transparent,
                          width: isCurrent ? 2.5 : 1.0,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: textColor,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewLegendItem(
    Color color,
    String label,
    bool isDark, {
    BoxBorder? border,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: border,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
