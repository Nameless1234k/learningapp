import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/controllers/practice_controller.dart';
import 'package:learningapp/controllers/quiz_play_controller.dart';
import 'package:learningapp/models/practice_model.dart';
import 'package:learningapp/models/subject_model.dart';
import 'package:learningapp/services/practice_service.dart';
import 'package:learningapp/services/subject_service.dart';

class MockSubjectService extends SubjectService {
  SubjectListModel? subjectsToReturn;
  bool shouldThrow = false;
  int submitCallCount = 0;
  Duration submitDelay = Duration.zero;

  @override
  Future<SubjectListModel> getSubjects({String? userId}) async {
    if (shouldThrow) throw Exception('Lỗi nạp môn học');
    return subjectsToReturn ??
        SubjectListModel(
          totalSubjects: 1,
          readSubjects: 1,
          subjects: [
            SubjectItem(
              id: 'sub-1',
              code: 'MLN111',
              name: 'Triết học',
              progressPercent: 40.0,
              totalLessons: 5,
              completedLessons: 2,
            ),
          ],
        );
  }
}

class MockPracticeService extends PracticeService {
  PracticeDashboardModel? dashboardToReturn;
  PracticePlayQuizModel? quizToReturn;
  QuizResultModel? resultToReturn;
  bool shouldThrow = false;
  int submitCallCount = 0;
  Duration submitDelay = Duration.zero;

  @override
  Future<PracticeDashboardModel> getDashboard({String? filter}) async {
    if (shouldThrow) throw Exception('Lỗi kết nối máy chủ');
    return dashboardToReturn ??
        PracticeDashboardModel(
          featuredExam: PracticeExamModel(
            id: 'exam-1',
            title: 'Đề Mới Nhất Số 1',
            subjectName: 'Triết học',
            totalQuestions: 10,
            timeLimit: 15,
            isCompleted: false,
            statusText: 'chưa làm',
          ),
          exams: [
            PracticeExamModel(
              id: 'exam-1',
              title: 'Đề Mới Nhất Số 1',
              subjectName: 'Triết học',
              totalQuestions: 10,
              timeLimit: 15,
              isCompleted: false,
              statusText: 'chưa làm',
            ),
            PracticeExamModel(
              id: 'exam-2',
              title: 'Đề Số 2 Đã Làm',
              subjectName: 'Kinh tế chính trị',
              totalQuestions: 20,
              timeLimit: 20,
              isCompleted: true,
              highestScore: 90,
              statusText: '90 điểm cao nhất',
            ),
          ],
        );
  }

  @override
  Future<PracticePlayQuizModel> getQuizPlay(String quizSetId) async {
    if (shouldThrow) throw Exception('Không tìm thấy đề thi');
    return quizToReturn ??
        PracticePlayQuizModel(
          id: quizSetId,
          title: 'Bộ đề thi thử',
          subjectName: 'Triết học',
          totalQuestions: 2,
          timeLimit: 10,
          questions: [
            PracticeQuestionModel(
              id: 'q1',
              order: 1,
              content: 'Câu hỏi 1?',
              lessonTitle: 'Bài 1: Khái luận',
              options: [
                PracticeOptionModel(id: 'opt1', optionKey: 'A', content: 'Đáp án A', isCorrect: true),
                PracticeOptionModel(id: 'opt2', optionKey: 'B', content: 'Đáp án B', isCorrect: false),
              ],
            ),
            PracticeQuestionModel(
              id: 'q2',
              order: 2,
              content: 'Câu hỏi 2?',
              lessonTitle: 'Bài 2: Phương pháp luận',
              options: [
                PracticeOptionModel(id: 'opt3', optionKey: 'A', content: 'Đáp án đúng 2', isCorrect: true),
                PracticeOptionModel(id: 'opt4', optionKey: 'B', content: 'Đáp án sai 2', isCorrect: false),
              ],
            ),
          ],
        );
  }

  @override
  Future<QuizResultModel> submitQuiz({
    required String quizSetId,
    required List<Map<String, dynamic>> answers,
    int? timeSpentSeconds,
  }) async {
    submitCallCount++;
    if (submitDelay > Duration.zero) {
      await Future.delayed(submitDelay);
    }
    if (shouldThrow) throw Exception('Lỗi nộp bài');
    return resultToReturn ??
        QuizResultModel(
          attemptId: 'att-123',
          score: 100,
          correctCount: 2,
          totalQuestions: 2,
          quizTitle: 'Bộ đề thi thử',
          summaryText: 'Đúng 2/2 câu · Bộ đề thi thử',
        );
  }
}

void main() {
  group('PracticeController Tests (Screen 11, 12, 13)', () {
    late MockPracticeService mockService;
    late MockSubjectService mockSubjectService;
    late PracticeController controller;

    setUp(() {
      mockService = MockPracticeService();
      mockSubjectService = MockSubjectService();
      controller = PracticeController(
        service: mockService,
        subjectService: mockSubjectService,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('TC-PC-01: loadDashboard nạp thành công dữ liệu và hiển thị đề mới nhất', () async {
      await controller.loadDashboard();

      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(controller.dashboardData, isNotNull);
      expect(controller.dashboardData?.featuredExam?.title, 'Đề Mới Nhất Số 1');
      expect(controller.displayedExams.length, 2);
    });

    test('TC-PC-02: Bộ lọc (Tất cả, Đã làm, Chưa làm) hoạt động chính xác', () async {
      await controller.loadDashboard();

      // Bộ lọc Tất cả
      controller.setFilter(PracticeFilter.all);
      expect(controller.displayedExams.length, 2);

      // Bộ lọc Đã làm
      controller.setFilter(PracticeFilter.completed);
      expect(controller.displayedExams.length, 1);
      expect(controller.displayedExams.first.title, 'Đề Số 2 Đã Làm');
      expect(controller.displayedExams.first.highestScore, 90);

      // Bộ lọc Chưa làm
      controller.setFilter(PracticeFilter.uncompleted);
      expect(controller.displayedExams.length, 1);
      expect(controller.displayedExams.first.title, 'Đề Mới Nhất Số 1');
      expect(controller.displayedExams.first.isCompleted, isFalse);
    });

    test('TC-PC-03: loadDashboard xử lý lỗi ngoại lệ an toàn', () async {
      mockService.shouldThrow = true;
      await controller.loadDashboard();

      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, contains('Lỗi kết nối máy chủ'));
      expect(controller.dashboardData, isNull);
    });
  });

  group('QuizPlayController Tests (Screen 18, 19, 20)', () {
    late MockPracticeService mockService;
    late QuizPlayController playController;

    setUp(() {
      mockService = MockPracticeService();
      playController = QuizPlayController(quizSetId: 'quiz-1', service: mockService);
    });

    tearDown(() {
      playController.dispose();
    });

    test('TC-QPC-01: loadQuiz nạp danh sách câu hỏi và khởi động timer', () async {
      await playController.loadQuiz();

      expect(playController.isLoading, isFalse);
      expect(playController.totalQuestions, 2);
      expect(playController.currentIndex, 0);
      expect(playController.currentQuestion?.content, 'Câu hỏi 1?');
      expect(playController.isLastQuestion, isFalse);
      expect(playController.remainingSeconds, 10 * 60);
      expect(playController.formattedRemainingTime, '10:00');
    });

    test('TC-QPC-02: Chọn đáp án và cho phép đổi đáp án trước khi nộp bài', () async {
      await playController.loadQuiz();

      final opt1 = playController.currentQuestion!.options.first;
      final opt2 = playController.currentQuestion!.options.last;

      playController.selectOption(opt1);
      expect(playController.isAnswered, isTrue);
      expect(playController.selectedOption?.id, opt1.id);

      // Cho phép chọn đổi sang đáp án khác trước khi nộp bài
      playController.selectOption(opt2);
      expect(playController.selectedOption?.id, opt2.id);
    });

    test('TC-QPC-03: Chuyển sang câu tiếp theo và xác định câu cuối cùng', () async {
      await playController.loadQuiz();

      final opt1 = playController.currentQuestion!.options.first;
      playController.selectOption(opt1);

      playController.nextQuestion();
      expect(playController.currentIndex, 1);
      expect(playController.isAnswered, isFalse);
      expect(playController.selectedOption, isNull);
      expect(playController.isLastQuestion, isTrue);
      expect(playController.currentQuestion?.content, 'Câu hỏi 2?');
    });

    test('TC-QPC-04: Nộp bài thi và nhận kết quả điểm số', () async {
      await playController.loadQuiz();

      final opt1 = playController.currentQuestion!.options.first;
      playController.selectOption(opt1);
      playController.nextQuestion();

      final opt3 = playController.currentQuestion!.options.first;
      playController.selectOption(opt3);

      final result = await playController.submitQuiz();
      expect(result, isNotNull);
      expect(result?.score, 100);
      expect(result?.correctCount, 2);
      expect(result?.summaryText, 'Đúng 2/2 câu · Bộ đề thi thử');
    });

    test('TC-QPC-05: Khởi động lại (restart) đưa về câu 1 và reset bộ đếm giờ', () async {
      await playController.loadQuiz();
      playController.selectOption(playController.currentQuestion!.options.first);
      playController.nextQuestion();
      expect(playController.currentIndex, 1);

      playController.restart();
      expect(playController.currentIndex, 0);
      expect(playController.isAnswered, isFalse);
      expect(playController.selectedOption, isNull);
      expect(playController.remainingSeconds, 10 * 60);
    });

    test('TC-QPC-06: Đề 0 câu hỏi không khởi động đồng hồ đếm ngược', () async {
      mockService.quizToReturn = PracticePlayQuizModel(
        id: 'empty-quiz',
        title: 'Đề rỗng',
        subjectName: 'Triết học',
        totalQuestions: 0,
        timeLimit: 15,
        questions: [],
      );

      await playController.loadQuiz();

      expect(playController.totalQuestions, 0);
      expect(playController.remainingSeconds, 0);
      expect(playController.isTimeUp, isFalse);
    });

    test('TC-QPC-07: Nộp bài lỗi giữ nguyên đáp án, cờ và quizData, chỉ gán submitErrorMessage', () async {
      await playController.loadQuiz();
      final opt1 = playController.currentQuestion!.options.first;
      playController.selectOption(opt1);
      playController.toggleFlag(playController.currentQuestion!.id);

      mockService.shouldThrow = true;
      final res = await playController.submitQuiz();

      expect(res, isNull);
      expect(playController.errorMessage, isNull);
      expect(playController.submitErrorMessage, contains('Lỗi nộp bài'));
      expect(playController.quizData, isNotNull);
      expect(playController.answeredCount, 1);
      expect(playController.isFlagged('q1'), isTrue);
    });

    test('TC-QPC-08: Chặn nộp bài 2 lần đồng thời khi đang xử lý submit', () async {
      await playController.loadQuiz();
      mockService.submitDelay = const Duration(milliseconds: 50);

      final firstCall = playController.submitQuiz();
      final secondCall = playController.submitQuiz();
      final results = await Future.wait([firstCall, secondCall]);

      expect(mockService.submitCallCount, 1);
      expect(results[0], isNotNull);
      expect(results[1], isNull);
    });
  });

  group('Practice Models Unit Tests', () {
    test('TC-MOD-P01: PracticeExamModel parse JSON chính xác kể cả kiểu dữ liệu ép chuỗi', () {
      final json = {
        'id': 'exam-99',
        'title': 'Đề ôn tập tổng hợp',
        'subjectId': 'sub-88',
        'subjectName': 'Triết học Mác - Lênin',
        'totalQuestions': '25',
        'timeLimit': '30',
        'isCompleted': true,
        'highestScore': '85',
        'statusText': '85 điểm cao nhất',
      };

      final model = PracticeExamModel.fromJson(json);
      expect(model.id, 'exam-99');
      expect(model.totalQuestions, 25);
      expect(model.timeLimit, 30);
      expect(model.isCompleted, isTrue);
      expect(model.highestScore, 85);
      expect(model.statusText, '85 điểm cao nhất');
    });

    test('TC-MOD-P02: PracticeDashboardModel parse đúng đề mới nhất và danh sách đề', () {
      final json = {
        'featuredExam': {
          'id': 'exam-featured',
          'title': 'Đề Mới Nhất Đặc Biệt',
          'subjectName': 'Kinh tế chính trị',
          'totalQuestions': 30,
          'timeLimit': 40,
          'isCompleted': false,
          'statusText': 'chưa làm',
        },
        'exams': [
          {
            'id': 'exam-1',
            'title': 'Đề 1',
            'subjectName': 'Kinh tế chính trị',
            'totalQuestions': 10,
            'timeLimit': 15,
            'isCompleted': false,
            'statusText': 'chưa làm',
          }
        ]
      };

      final dashboard = PracticeDashboardModel.fromJson(json);
      expect(dashboard.featuredExam?.id, 'exam-featured');
      expect(dashboard.featuredExam?.title, 'Đề Mới Nhất Đặc Biệt');
      expect(dashboard.exams.length, 1);
    });

    test('TC-MOD-P03: QuizResultModel parse timeSpentSeconds, questions và userAnswers', () {
      final json = {
        'attemptId': 'att-1',
        'score': 80,
        'correctCount': 4,
        'totalQuestions': 5,
        'timeSpentSeconds': 95,
        'quizTitle': 'Đề kiểm tra',
        'summaryText': 'Đúng 4/5 câu · Đề kiểm tra',
        'userAnswers': {'q1': 'opt-a'},
        'questions': [
          {
            'id': 'q1',
            'order': 1,
            'content': 'Nội dung?',
            'explanation': 'Vì A đúng',
            'options': [
              {'id': 'opt-a', 'optionKey': 'A', 'content': 'Đáp án A', 'isCorrect': true},
            ],
          }
        ],
      };

      final model = QuizResultModel.fromJson(json);
      expect(model.timeSpentSeconds, 95);
      expect(model.userAnswers['q1'], 'opt-a');
      expect(model.questions.length, 1);
      expect(model.questions.first.explanation, 'Vì A đúng');
      expect(model.questions.first.options.first.isCorrect, isTrue);
    });
  });
}
