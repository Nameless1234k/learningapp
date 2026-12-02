import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/models/practice_model.dart';
import 'package:learningapp/screens/practice_screen.dart';
import 'package:learningapp/widgets/practice_featured_banner.dart';

void main() {
  testWidgets('PracticeScreen renders properly in Light Mode', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        themeMode: ThemeMode.light,
        home: PracticeScreen(),
      ),
    );

    expect(find.text('Luyện tập'), findsOneWidget);
    expect(find.text('Trắc nghiệm có giải thích'), findsOneWidget);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFFF8FAFC));
  });

  testWidgets('PracticeScreen renders properly in Dark Mode', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData.dark(),
        home: const PracticeScreen(),
      ),
    );

    expect(find.text('Luyện tập'), findsOneWidget);
    expect(find.text('Trắc nghiệm có giải thích'), findsOneWidget);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFF0F172A));

    final titleText = tester.widget<Text>(find.text('Luyện tập'));
    expect(titleText.style?.color, const Color(0xFFF8FAFC));
  });

  group('PracticeFeaturedBanner Dark & Light Mode Tests', () {
    final sampleExam = PracticeExamModel(
      id: 'exam-1',
      title: 'Đề thi trắc nghiệm Triết học Mác - Lênin',
      totalQuestions: 40,
      timeLimit: 50,
      subjectName: 'Triết học Mác - Lênin',
      isCompleted: false,
      statusText: 'chưa làm',
    );

    testWidgets('PracticeFeaturedBanner renders correct colors in Light Mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          themeMode: ThemeMode.light,
          home: Scaffold(
            body: PracticeFeaturedBanner(
              exam: sampleExam,
              onStart: () {},
            ),
          ),
        ),
      );

      expect(find.text('ĐỀ MỚI NHẤT'), findsOneWidget);
      expect(find.text('Đề thi trắc nghiệm Triết học Mác - Lênin'), findsOneWidget);
      expect(find.text('40 câu - 50 phút • Triết học Mác - Lênin'), findsOneWidget);
      expect(find.text('Bắt đầu làm'), findsOneWidget);

      final containerFinder = find.byType(Container).first;
      final container = tester.widget<Container>(containerFinder);
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, const Color(0xFF15193B));
      expect(decoration.border, isNull);

      final titleText = tester.widget<Text>(find.text('Đề thi trắc nghiệm Triết học Mác - Lênin'));
      expect(titleText.style?.color, Colors.white);
    });

    testWidgets('PracticeFeaturedBanner renders high-contrast & accessible colors in Dark Mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          themeMode: ThemeMode.dark,
          darkTheme: ThemeData.dark(),
          home: Scaffold(
            body: PracticeFeaturedBanner(
              exam: sampleExam,
              onStart: () {},
            ),
          ),
        ),
      );

      expect(find.text('ĐỀ MỚI NHẤT'), findsOneWidget);
      expect(find.text('Đề thi trắc nghiệm Triết học Mác - Lênin'), findsOneWidget);
      expect(find.text('Bắt đầu làm'), findsOneWidget);

      final containerFinder = find.byType(Container).first;
      final container = tester.widget<Container>(containerFinder);
      final decoration = container.decoration as BoxDecoration;

      // Khung thẻ có màu Slate 800 dễ nhìn và viền Slate 700 rõ ràng
      expect(decoration.color, const Color(0xFF1E293B));
      expect(decoration.border, isNotNull);
      final border = decoration.border as Border;
      expect(border.top.color, const Color(0xFF334155));

      // Tiêu đề màu trắng sáng tương phản cao
      final titleText = tester.widget<Text>(find.text('Đề thi trắc nghiệm Triết học Mác - Lênin'));
      expect(titleText.style?.color, const Color(0xFFF8FAFC));

      // Tag ĐỀ MỚI NHẤT có màu xanh Sky nổi bật
      final tagText = tester.widget<Text>(find.text('ĐỀ MỚI NHẤT'));
      expect(tagText.style?.color, const Color(0xFF38BDF8));

      // Nút bấm có nền xanh Sky và chữ tối tương phản dễ đọc
      final btnText = tester.widget<Text>(find.text('Bắt đầu làm'));
      expect(btnText.style?.color, const Color(0xFF0F172A));
    });
  });
}
