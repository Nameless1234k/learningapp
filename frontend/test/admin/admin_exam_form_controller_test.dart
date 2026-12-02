import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/admin/controllers/admin_exam_form_controller.dart';
import 'package:learningapp/admin/models/admin_lesson_model.dart';
import 'package:learningapp/admin/models/admin_subject_model.dart';
import 'package:learningapp/admin/screens/admin_exam_form_screen.dart';

void main() {
  final List<AdminSubjectModel> testSubjects = [
    AdminSubjectModel(
      id: 'sub_1',
      code: 'TRIET',
      name: 'Triết học Mác - Lênin',
      displayOrder: 1,
    ),
    AdminSubjectModel(
      id: 'sub_2',
      code: 'KTCT',
      name: 'Kinh tế chính trị',
      displayOrder: 2,
    ),
  ];

  final List<AdminLessonModel> testLessons = [
    AdminLessonModel(
      id: 'les_1',
      subjectId: 'sub_1',
      subjectName: 'Triết học Mác - Lênin',
      subjectCode: 'TRIET',
      lessonNo: 1,
      title: 'Bài 1: Khái luận về triết học',
      createdAt: '2026-10-01',
    ),
    AdminLessonModel(
      id: 'les_2',
      subjectId: 'sub_1',
      subjectName: 'Triết học Mác - Lênin',
      subjectCode: 'TRIET',
      lessonNo: 2,
      title: 'Bài 2: Chủ nghĩa duy vật biện chứng',
      createdAt: '2026-10-01',
    ),
    AdminLessonModel(
      id: 'les_3',
      subjectId: 'sub_2',
      subjectName: 'Kinh tế chính trị',
      subjectCode: 'KTCT',
      lessonNo: 1,
      title: 'Bài 1: Đối tượng kinh tế chính trị',
      createdAt: '2026-10-01',
    ),
  ];

  group('AdminExamFormController Unit Tests (MVC)', () {
    late AdminExamFormController controller;

    setUp(() {
      controller = AdminExamFormController(
        subjects: testSubjects,
        lessons: testLessons,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('TC-FORM-01: Khởi tạo mặc định có 1 câu hỏi và mặc định "Không gắn bài" (selectedLessonId = null)', () {
      expect(controller.isEdit, isFalse);
      expect(controller.titleController.text, isEmpty);
      expect(controller.timeLimitController.text, isEmpty);
      expect(controller.selectedSubjectId, equals('sub_1'));
      expect(controller.questions.length, equals(1));
      // Quan trọng: Mặc định câu hỏi không được gắn bài (null)
      expect(controller.questions.first.selectedLessonId, isNull);
      expect(controller.questions.first.options.length, equals(4));
    });

    test('TC-FORM-02: Thêm câu hỏi mới thì câu hỏi mới cũng mặc định "Không gắn bài" (selectedLessonId = null)', () {
      controller.addEmptyQuestion();
      expect(controller.questions.length, equals(2));
      expect(controller.questions[1].selectedLessonId, isNull);
      expect(controller.questions[1].options.length, equals(4));
    });

    test('TC-FORM-03: Xóa câu hỏi và bảo vệ không cho xóa khi chỉ còn 1 câu', () {
      controller.addEmptyQuestion();
      expect(controller.questions.length, equals(2));

      controller.removeQuestion(1);
      expect(controller.questions.length, equals(1));

      // Xóa câu cuối cùng phải ném exception
      expect(() => controller.removeQuestion(0), throwsA(isA<Exception>()));
    });

    test('TC-FORM-04: Tăng và giảm thời gian làm bài chính xác', () {
      controller.incrementTimeLimit();
      expect(controller.timeLimitController.text, equals('1'));

      controller.incrementTimeLimit();
      expect(controller.timeLimitController.text, equals('2'));

      controller.decrementTimeLimit();
      expect(controller.timeLimitController.text, equals('1'));

      // Giảm khi đang = 1 sẽ không giảm tiếp xuống 0
      controller.decrementTimeLimit();
      expect(controller.timeLimitController.text, equals('1'));
    });

    test('TC-FORM-05: Đánh dấu phương án đúng duy nhất cho câu hỏi', () {
      controller.setCorrectOption(0, 'B');
      final options = controller.questions[0].options;
      expect(options.firstWhere((o) => o.key == 'A').isCorrect, isFalse);
      expect(options.firstWhere((o) => o.key == 'B').isCorrect, isTrue);
      expect(options.firstWhere((o) => o.key == 'C').isCorrect, isFalse);
      expect(options.firstWhere((o) => o.key == 'D').isCorrect, isFalse);

      // Đổi sang D
      controller.setCorrectOption(0, 'D');
      expect(options.firstWhere((o) => o.key == 'B').isCorrect, isFalse);
      expect(options.firstWhere((o) => o.key == 'D').isCorrect, isTrue);
    });

    test('TC-FORM-06: Khi đổi môn học, câu hỏi có bài học không thuộc môn mới sẽ tự reset về null ("Không gắn bài")', () {
      controller.setQuestionLesson(0, 'les_1'); // Thuộc sub_1
      expect(controller.questions[0].selectedLessonId, equals('les_1'));

      // Đổi sang sub_2
      controller.onSubjectChanged('sub_2');
      expect(controller.selectedSubjectId, equals('sub_2'));
      // les_1 không thuộc sub_2 -> Phải tự reset về null
      expect(controller.questions[0].selectedLessonId, isNull);
    });

    test('TC-FORM-07: Validation bắt lỗi đầy đủ theo quy tắc nghiệp vụ', () {
      // 1. Chưa nhập tiêu đề
      expect(controller.validate(), contains('tên đề thi'));

      controller.titleController.text = 'Đề thi giữa kỳ';
      // 2. Chưa nhập thời gian
      expect(controller.validate(), contains('thời gian'));

      controller.timeLimitController.text = '45';
      // 3. Chưa nhập nội dung câu hỏi 1
      expect(controller.validate(), contains('nội dung cho Câu 1'));

      controller.questions[0].contentController.text = 'Triết học là gì?';
      // 4. Chưa nhập đáp án
      expect(controller.validate(), contains('chưa nhập đủ nội dung đáp án'));

      for (final opt in controller.questions[0].options) {
        opt.contentController.text = 'Đáp án ${opt.key}';
      }
      // 5. Chưa chọn đáp án đúng
      expect(controller.validate(), contains('chưa được chọn đáp án đúng'));

      controller.setCorrectOption(0, 'A');
      // 6. Hợp lệ
      expect(controller.validate(), isNull);
    });

    test('TC-FORM-08: buildQuestionModels và submit thành công khi dữ liệu hợp lệ', () async {
      controller.titleController.text = 'Đề thi cuối kỳ';
      controller.timeLimitController.text = '60';
      controller.questions[0].contentController.text = 'Nội dung câu 1';
      for (final opt in controller.questions[0].options) {
        opt.contentController.text = 'Nội dung ${opt.key}';
      }
      controller.setCorrectOption(0, 'C');

      bool saved = false;
      await controller.submit(
        onSave: ({
          required title,
          required subjectId,
          required timeLimit,
          required questions,
        }) async {
          saved = true;
          expect(title, equals('Đề thi cuối kỳ'));
          expect(subjectId, equals('sub_1'));
          expect(timeLimit, equals(60));
          expect(questions.length, equals(1));
          expect(questions.first.content, equals('Nội dung câu 1'));
          expect(questions.first.lessonId, isNull); // Không gắn bài
          expect(questions.first.options.firstWhere((o) => o.optionKey == 'C').isCorrect, isTrue);
        },
      );
      expect(saved, isTrue);
    });
  });

  group('AdminExamFormScreen Widget Tests', () {
    testWidgets('TC-UI-01: "Liên quan đến" là văn bản thuần (không icon, không khung) và mặc định hiển thị "Không gắn bài"', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1400));

      await tester.pumpWidget(
        MaterialApp(
          home: AdminExamFormScreen(
            subjects: testSubjects,
            lessons: testLessons,
            onSave: ({required title, required subjectId, required timeLimit, required questions}) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Kiểm tra nhãn "Liên quan đến" hiển thị
      final labelFinder = find.text('Liên quan đến');
      expect(labelFinder, findsOneWidget);

      // 2. Đảm bảo KHÔNG còn Icon Icons.menu_book_outlined cạnh nhãn
      expect(find.byIcon(Icons.menu_book_outlined), findsNothing);

      // 3. Kiểm tra Dropdown hiển thị chữ "Không gắn bài" theo đúng yêu cầu default
      expect(find.text('Không gắn bài'), findsAtLeastNWidgets(1));

      // 4. Nhấn nút "Thêm câu hỏi", câu 2 cũng phải hiển thị "Không gắn bài"
      final addBtn = find.text('Thêm câu hỏi');
      await tester.ensureVisible(addBtn);
      await tester.tap(addBtn);
      await tester.pumpAndSettle();

      expect(find.text('Câu 2'), findsOneWidget);
      expect(find.text('Không gắn bài'), findsAtLeastNWidgets(2));
    });
  });
}
