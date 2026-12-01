import 'dart:async';
import 'package:flutter/material.dart';
import '../models/practice_model.dart';
import '../services/practice_service.dart';

// =========================================================================================
// [TÊN FILE: quiz_play_controller.dart]
// [VỊ TRÍ]: lib/controllers/quiz_play_controller.dart
// [MỤC ĐÍCH]: Bộ điều khiển trạng thái (Controller trong MVC) cho quá trình làm bài thi.
// - Hỗ trợ làm bài tự do không theo thứ tự (Next/Previous & Jump câu).
// - Đánh dấu cắm cờ (Flag) cho câu hỏi cần xem lại.
// - Phản hồi tức thì khi chọn đáp án (Instant feedback).
// - Đồng hồ đếm ngược và tự động nộp bài khi hết giờ.
// =========================================================================================

class QuizPlayController extends ChangeNotifier {
  final PracticeService _service;
  final String quizSetId;
  bool _isDisposed = false;

  Timer? _countdownTimer;
  int _remainingSeconds = 0;
  bool _isTimeUp = false;
  VoidCallback? onTimeUp;

  QuizPlayController({
    required this.quizSetId,
    PracticeService? service,
  }) : _service = service ?? PracticeService();

  @override
  void dispose() {
    _isDisposed = true;
    _countdownTimer?.cancel();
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

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _submitErrorMessage;
  String? get submitErrorMessage => _submitErrorMessage;

  PracticePlayQuizModel? _quizData;
  PracticePlayQuizModel? get quizData => _quizData;

  int _currentIndex = 0;
  int get currentIndex => _currentIndex;

  PracticeOptionModel? _selectedOption;
  PracticeOptionModel? get selectedOption => _selectedOption;

  bool _isAnswered = false;
  bool get isAnswered => _isAnswered;

  DateTime? _startTime;
  final Map<String, String?> _userAnswers = {}; // questionId -> selectedOptionId
  Map<String, String?> get userAnswers => Map.unmodifiable(_userAnswers);

  final Set<String> _flaggedQuestionIds = {}; // questionId -> isFlagged
  Set<String> get flaggedQuestionIds => Set.unmodifiable(_flaggedQuestionIds);

  QuizResultModel? _result;
  QuizResultModel? get result => _result;

  /// Số giây còn lại của bộ đếm ngược
  int get remainingSeconds => _remainingSeconds;

  /// Cờ báo hiệu đã hết giờ làm bài
  bool get isTimeUp => _isTimeUp;

  /// Chuỗi hiển thị định dạng phút:giây (MM:SS) cho bộ đếm ngược
  String get formattedRemainingTime {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Lấy danh sách câu hỏi
  List<PracticeQuestionModel> get questions => _quizData?.questions ?? [];

  /// Tổng số câu hỏi
  int get totalQuestions => questions.length;

  /// Số câu đã trả lời
  int get answeredCount => _userAnswers.values.where((v) => v != null).length;

  /// Câu hỏi hiện tại
  PracticeQuestionModel? get currentQuestion =>
      questions.isNotEmpty && _currentIndex < questions.length ? questions[_currentIndex] : null;

  /// Có phải là câu hỏi đầu tiên không
  bool get isFirstQuestion => _currentIndex == 0;

  /// Có phải là câu hỏi cuối cùng không
  bool get isLastQuestion => _currentIndex == totalQuestions - 1;

  /// Tiến độ câu hiện tại từ 0.0 đến 1.0 (cho Progress Bar)
  double get progress => totalQuestions > 0 ? (_currentIndex + 1) / totalQuestions : 0.0;

  /// Kiểm tra xem câu hỏi có được cắm cờ không
  bool isFlagged(String questionId) => _flaggedQuestionIds.contains(questionId);

  /// Bật/tắt cắm cờ cho câu hỏi
  void toggleFlag(String questionId) {
    if (_flaggedQuestionIds.contains(questionId)) {
      _flaggedQuestionIds.remove(questionId);
    } else {
      _flaggedQuestionIds.add(questionId);
    }
    notifyListeners();
  }

  /// Kiểm tra xem câu hỏi đã được làm chưa
  bool isQuestionAnswered(String questionId) => _userAnswers[questionId] != null;

  /// Lấy ID đáp án mà người dùng đã chọn cho câu hỏi này
  String? getSelectedOptionId(String questionId) => _userAnswers[questionId];

  /// Nạp danh sách câu hỏi từ Backend và kích hoạt đồng hồ đếm ngược
  Future<void> loadQuiz() async {
    _isLoading = true;
    _errorMessage = null;
    _submitErrorMessage = null;
    notifyListeners();

    try {
      final data = await _service.getQuizPlay(quizSetId);
      _quizData = data;
      _currentIndex = 0;
      _selectedOption = null;
      _isAnswered = false;
      _userAnswers.clear();
      _flaggedQuestionIds.clear();
      _startTime = DateTime.now();
      _errorMessage = null;

      // Chỉ khởi động bộ đếm ngược khi đề thi có câu hỏi
      if (data.questions.isNotEmpty) {
        _startCountdown(data.timeLimit);
      } else {
        _countdownTimer?.cancel();
        _remainingSeconds = 0;
        _isTimeUp = false;
      }
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Khởi chạy bộ đếm ngược (đơn vị: phút)
  void _startCountdown(int timeLimitMinutes) {
    _countdownTimer?.cancel();
    final totalMinutes = timeLimitMinutes > 0 ? timeLimitMinutes : 20;
    _remainingSeconds = totalMinutes * 60;
    _isTimeUp = false;
    _startTimerLoop();
  }

  /// Chạy vòng lặp đếm ngược mỗi giây từ giá trị [_remainingSeconds] hiện tại
  void _startTimerLoop() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        _remainingSeconds--;
        notifyListeners();
      } else {
        _countdownTimer?.cancel();
        _isTimeUp = true;
        notifyListeners();
        onTimeUp?.call();
      }
    });
  }

  /// Người dùng chạm chọn một phương án A, B, C, D (Cho phép chọn hoặc đổi đáp án trước khi nộp bài)
  void selectOption(PracticeOptionModel option) {
    if (currentQuestion == null || _isTimeUp || _isSubmitting) return;

    _selectedOption = option;
    _isAnswered = true;
    _userAnswers[currentQuestion!.id] = option.id;
    notifyListeners();
  }

  /// Chuyển đến câu hỏi chỉ định theo index (cho Drawer hoặc mũi tên)
  void goToQuestion(int index) {
    if (index < 0 || index >= totalQuestions) return;
    _currentIndex = index;
    _updateSelectedOptionForCurrentQuestion();
    notifyListeners();
  }

  /// Chuyển về câu trước đó (Mũi tên Trái)
  void previousQuestion() {
    if (_currentIndex > 0) {
      goToQuestion(_currentIndex - 1);
    }
  }

  /// Chuyển sang câu tiếp theo (Mũi tên Phải)
  void nextQuestion() {
    if (_currentIndex < totalQuestions - 1) {
      goToQuestion(_currentIndex + 1);
    }
  }

  /// Cập nhật trạng thái option đã chọn cho câu hỏi hiện tại
  void _updateSelectedOptionForCurrentQuestion() {
    final q = currentQuestion;
    if (q == null) {
      _selectedOption = null;
      _isAnswered = false;
      return;
    }
    final selectedOptId = _userAnswers[q.id];
    if (selectedOptId != null) {
      _selectedOption = q.options.cast<PracticeOptionModel?>().firstWhere(
            (opt) => opt?.id == selectedOptId,
            orElse: () => null,
          );
      _isAnswered = true;
    } else {
      _selectedOption = null;
      _isAnswered = false;
    }
  }

  /// Nộp bài thi lên server (tự động hoặc người dùng nhấn nộp)
  /// Khi lỗi mạng, giữ nguyên toàn bộ bài làm trong RAM và lưu thông báo vào [submitErrorMessage].
  Future<QuizResultModel?> submitQuiz() async {
    if (_quizData == null || _isSubmitting) return null;

    _countdownTimer?.cancel();
    _isSubmitting = true;
    _submitErrorMessage = null;
    notifyListeners();

    try {
      final answersList = <Map<String, dynamic>>[];
      for (final q in questions) {
        answersList.add({
          'questionId': q.id,
          'selectedOptionId': _userAnswers[q.id], // null nếu chưa kịp chọn -> backend tính là SAI
        });
      }

      final elapsedSeconds = _startTime != null
          ? DateTime.now().difference(_startTime!).inSeconds
          : 0;

      final res = await _service.submitQuiz(
        quizSetId: quizSetId,
        answers: answersList,
        timeSpentSeconds: elapsedSeconds,
      );
      _result = res;
      return res;
    } catch (e) {
      _submitErrorMessage = e.toString().replaceAll('Exception: ', '');
      // Nếu chưa hết giờ mà nộp lỗi mạng thì cho đồng hồ chạy tiếp
      if (!_isTimeUp && _remainingSeconds > 0) {
        _startTimerLoop();
      }
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Khởi động lại cùng bộ đề từ đầu
  void restart() {
    _currentIndex = 0;
    _selectedOption = null;
    _isAnswered = false;
    _userAnswers.clear();
    _flaggedQuestionIds.clear();
    _startTime = DateTime.now();
    _result = null;
    _submitErrorMessage = null;
    if (_quizData != null && _quizData!.questions.isNotEmpty) {
      _startCountdown(_quizData!.timeLimit);
    }
    notifyListeners();
  }
}
