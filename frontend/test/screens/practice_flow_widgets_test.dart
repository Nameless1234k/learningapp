import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/models/practice_model.dart';
import 'package:learningapp/models/user_profile_model.dart';
import 'package:learningapp/screens/quiz_play_screen.dart';
import 'package:learningapp/screens/quiz_result_screen.dart';
import 'package:learningapp/services/practice_service.dart';
import 'package:learningapp/widgets/practice_exam_card.dart';
import 'package:learningapp/widgets/profile_score_chart.dart';

class _FakePracticeService extends PracticeService {
  PracticePlayQuizModel? quizToReturn;
  QuizResultModel? reviewToReturn;
  bool failSubmit = false;

  @override
  Future<PracticePlayQuizModel> getQuizPlay(String quizSetId) async {
    return quizToReturn ??
        PracticePlayQuizModel(
          id: quizSetId,
          title: 'Đề mẫu',
          subjectName: 'Triết học',
          totalQuestions: 1,
          timeLimit: 10,
          questions: [
            PracticeQuestionModel(
              id: 'q1',
              order: 1,
              content: 'Câu hỏi mẫu 1?',
              options: [
                PracticeOptionModel(id: 'o1', optionKey: 'A', content: 'Chọn A', isCorrect: false),
                PracticeOptionModel(id: 'o2', optionKey: 'B', content: 'Chọn B', isCorrect: false),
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
    if (failSubmit) {
      throw Exception('Mất kết nối máy chủ');
    }
    return QuizResultModel(
      attemptId: 'att-1',
      score: 100,
      correctCount: 1,
      totalQuestions: 1,
      timeSpentSeconds: timeSpentSeconds ?? 30,
      quizTitle: 'Đề mẫu',
      summaryText: 'Đúng 1/1 câu · Đề mẫu',
      questions: [
        PracticeQuestionModel(
          id: 'q1',
          order: 1,
          content: 'Câu hỏi mẫu 1?',
          explanation: 'Giải thích A đúng',
          lessonTitle: 'Bài 1',
          options: [
            PracticeOptionModel(id: 'o1', optionKey: 'A', content: 'Chọn A', isCorrect: true),
            PracticeOptionModel(id: 'o2', optionKey: 'B', content: 'Chọn B', isCorrect: false),
          ],
        ),
      ],
      userAnswers: {'q1': 'o1'},
    );
  }

  @override
  Future<QuizResultModel> getAttemptReview(String attemptId) async {
    return reviewToReturn ??
        QuizResultModel(
          attemptId: attemptId,
          score: 80,
          correctCount: 4,
          totalQuestions: 5,
          timeSpentSeconds: 70,
          quizTitle: 'Đề mẫu',
          summaryText: 'Đúng 4/5 câu · Đề mẫu',
          questions: [
            PracticeQuestionModel(
              id: 'q1',
              order: 1,
              content: 'Câu từ lịch sử?',
              explanation: 'Lời giải lịch sử',
              options: [
                PracticeOptionModel(id: 'o1', optionKey: 'A', content: 'Đáp án A', isCorrect: true),
              ],
            ),
          ],
          userAnswers: {'q1': 'o1'},
        );
  }
}

void main() {
  group('PracticeExamCard Widget Tests', () {
    testWidgets('Hiển thị "chưa làm" và ẩn nút Xem lời giải khi chưa làm', (tester) async {
      final exam = PracticeExamModel(
        id: 'e1',
        title: 'Đề chưa làm',
        subjectName: 'Triết học',
        totalQuestions: 10,
        timeLimit: 15,
        isCompleted: false,
        statusText: 'chưa làm',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PracticeExamCard(exam: exam, onTap: () {}),
          ),
        ),
      );

      expect(find.text('chưa làm'), findsOneWidget);
      expect(find.text('Xem lời giải'), findsNothing);
    });

    testWidgets('Hiển thị nút nhỏ "Xem lời giải" dưới điểm cao nhất khi đã làm và bấm thẻ để làm lại', (tester) async {
      bool tappedSolution = false;
      bool tappedCard = false;

      final exam = PracticeExamModel(
        id: 'e2',
        title: 'Đề đã làm',
        subjectName: 'KTCT',
        totalQuestions: 20,
        timeLimit: 25,
        isCompleted: true,
        highestScore: 85,
        statusText: '85 điểm cao nhất',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PracticeExamCard(
              exam: exam,
              onTap: () => tappedCard = true,
              onViewSolution: () => tappedSolution = true,
            ),
          ),
        ),
      );

      expect(find.text('85'), findsOneWidget);
      expect(find.text('điểm cao nhất'), findsOneWidget);
      expect(find.text('Xem lời giải'), findsOneWidget);
      expect(find.byIcon(Icons.menu_book_rounded), findsNothing);
      expect(find.text('Làm lại'), findsNothing);

      // Kiểm tra nút Xem lời giải nằm bên dưới dòng "điểm cao nhất"
      final scoreLabelBottom = tester.getBottomRight(find.text('điểm cao nhất')).dy;
      final solutionTop = tester.getTopLeft(find.text('Xem lời giải')).dy;
      expect(solutionTop, greaterThan(scoreLabelBottom));

      await tester.tap(find.text('Xem lời giải'));
      expect(tappedSolution, isTrue);

      await tester.tap(find.text('Đề đã làm'));
      expect(tappedCard, isTrue);
    });
  });

  group('QuizPlayScreen Resilience Tests', () {
    testWidgets('Đề 0 câu hỏi hiển thị thông báo và nút Quay lại', (tester) async {
      final service = _FakePracticeService()
        ..quizToReturn = PracticePlayQuizModel(
          id: 'empty',
          title: 'Đề trống',
          subjectName: 'Triết học',
          totalQuestions: 0,
          timeLimit: 10,
          questions: [],
        );

      await tester.pumpWidget(
        MaterialApp(
          home: QuizPlayScreen(quizSetId: 'empty', practiceService: service),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đề thi này hiện chưa có câu hỏi nào.'), findsOneWidget);
      expect(find.text('Quay lại'), findsOneWidget);
    });

    testWidgets('Nộp bài thất bại giữ nguyên câu hỏi/đáp án đã chọn và báo lỗi qua SnackBar', (tester) async {
      final service = _FakePracticeService()..failSubmit = true;

      await tester.pumpWidget(
        MaterialApp(
          home: QuizPlayScreen(quizSetId: 'q-set', practiceService: service),
        ),
      );
      await tester.pumpAndSettle();

      // Chọn đáp án A
      await tester.tap(find.text('Chọn A'));
      await tester.pump();

      // Bấm Nộp bài -> Xác nhận Nộp bài
      await tester.tap(find.text('Nộp bài'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nộp bài').last);
      await tester.pumpAndSettle();

      // Vẫn ở nguyên màn hình làm bài và thấy thông báo lỗi
      expect(find.text('Câu hỏi mẫu 1?'), findsOneWidget);
      expect(find.textContaining('Mất kết nối máy chủ'), findsOneWidget);
    });
  });

  group('QuizResultScreen Tests', () {
    testWidgets('Hiển thị điểm, thời gian làm bài và nút Làm lại hoạt động', (tester) async {
      String? poppedAction;
      final result = QuizResultModel(
        attemptId: 'att-1',
        score: 90,
        correctCount: 9,
        totalQuestions: 10,
        timeSpentSeconds: 125,
        quizTitle: 'Đề 1',
        summaryText: 'Đúng 9/10 câu · Đề 1',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  poppedAction = await Navigator.of(context).push<String?>(
                    MaterialPageRoute(
                      builder: (_) => QuizResultScreen(
                        result: result,
                        quizSetId: 'e1',
                      ),
                    ),
                  );
                },
                child: const Text('Mở kết quả'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở kết quả'));
      await tester.pumpAndSettle();

      expect(find.text('90'), findsOneWidget);
      expect(find.text('Thời gian làm bài: 02:05'), findsOneWidget);
      expect(find.text('Làm lại'), findsOneWidget);
      expect(find.text('Quay về trang luyện tập'), findsOneWidget);

      await tester.tap(find.text('Làm lại'));
      await tester.pumpAndSettle();
      expect(poppedAction, 'retake');
    });

    testWidgets('initialReviewMode mở thẳng màn lời giải và hỗ trợ chọn lịch sử lần làm', (tester) async {
      final service = _FakePracticeService();
      final result = QuizResultModel(
        attemptId: 'att-2',
        score: 100,
        correctCount: 1,
        totalQuestions: 1,
        quizTitle: 'Đề 1',
        summaryText: 'Đúng 1/1 câu · Đề 1',
        questions: [
          PracticeQuestionModel(
            id: 'q1',
            order: 1,
            content: 'Câu mới nhất?',
            explanation: 'Giải thích mới nhất',
            lessonTitle: 'Bài 2',
            options: [
              PracticeOptionModel(id: 'o1', optionKey: 'A', content: 'A', isCorrect: true),
            ],
          ),
        ],
        userAnswers: {'q1': 'o1'},
      );

      final attempts = [
        QuizAttemptSummaryModel(attemptId: 'att-2', score: 100, correctCount: 1, totalQuestions: 1),
        QuizAttemptSummaryModel(attemptId: 'att-1', score: 80, correctCount: 4, totalQuestions: 5),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: QuizResultScreen(
            result: result,
            quizSetId: 'e1',
            initialReviewMode: true,
            attempts: attempts,
            practiceService: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Xem lời giải chi tiết'), findsOneWidget);
      expect(find.text('Câu mới nhất?'), findsOneWidget);
      expect(find.text('Giải thích mới nhất'), findsOneWidget);
      expect(find.byTooltip('Chọn lần làm khác'), findsOneWidget);
    });
  });

  group('ProfileScoreChart Dynamic Tests', () {
    testWidgets('Hiển thị trạng thái rỗng khi hasData = false', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileScoreChart(
              isLoading: false,
              stats: UserStatisticsModel(
                hasData: false,
                totalQuestions: 0,
                message: 'Chưa có thống kê',
                description: 'Desc',
                subjectScores: [],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Chưa có thống kê'), findsOneWidget);
    });

    testWidgets('Vẽ cột động theo dữ liệu thực kèm trục X, trục Y chia vạch và cuộn ngang khi > 5 môn', (tester) async {
      final stats = UserStatisticsModel(
        hasData: true,
        totalQuestions: 80,
        message: 'OK',
        description: 'Desc',
        subjectScores: [
          SubjectScoreModel(subjectCode: 'MLN', subjectName: 'Triết học', score: 85.5),
          SubjectScoreModel(subjectCode: 'KTCT', subjectName: 'Kinh tế', score: 90.0),
          SubjectScoreModel(subjectCode: 'CNXH', subjectName: 'CNXHKH', score: 70.0),
          SubjectScoreModel(subjectCode: 'LSD', subjectName: 'Lịch sử Đảng', score: 65.0),
          SubjectScoreModel(subjectCode: 'TTHCM', subjectName: 'Tư tưởng HCM', score: 95.0),
          SubjectScoreModel(subjectCode: 'PLDC', subjectName: 'Pháp luật', score: 88.0),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileScoreChart(isLoading: false, stats: stats),
          ),
        ),
      );

      expect(find.text('Dựa trên 80 câu trắc nghiệm đã làm'), findsOneWidget);
      expect(find.text('Điểm TB (Trục Y)'), findsOneWidget);
      expect(find.text('Môn học (Trục X)'), findsOneWidget);
      // Vạch chia trục Y
      expect(find.text('100'), findsOneWidget);
      expect(find.text('75'), findsOneWidget);
      expect(find.text('50'), findsOneWidget);
      expect(find.text('25'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      // Cột và nhãn trục X
      expect(find.text('MLN'), findsOneWidget);
      expect(find.text('85.5'), findsOneWidget);
      expect(find.text('PLDC'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });
}
