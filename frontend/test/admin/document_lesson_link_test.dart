import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/admin/controllers/admin_document_controller.dart';
import 'package:learningapp/admin/models/admin_document_model.dart';
import 'package:learningapp/admin/models/admin_lesson_model.dart';
import 'package:learningapp/admin/models/admin_subject_model.dart';
import 'package:learningapp/admin/widgets/admin_document_library_table.dart';
import 'package:learningapp/admin/widgets/document_dialog.dart';
import 'package:learningapp/admin/widgets/lesson_dialog.dart';
import 'package:learningapp/admin/widgets/pdf_dropzone_field.dart';

void main() {
  final sub1 = AdminSubjectModel(
    id: 'sub-1',
    code: 'TRIET',
    name: 'Triết học Mác - Lênin',
    displayOrder: 1,
    createdAt: '',
  );
  final sub2 = AdminSubjectModel(
    id: 'sub-2',
    code: 'CNXH',
    name: 'Chủ nghĩa xã hội khoa học',
    displayOrder: 2,
    createdAt: '',
  );

  final docSub1 = AdminDocumentModel(
    id: 'doc-1',
    subjectId: 'sub-1',
    subjectName: sub1.name,
    subjectCode: sub1.code,
    fileName: 'giao_trinh_triet.pdf',
    totalPages: 42,
    fileSizeMb: 1.5,
    createdAt: '2026-12-10 08:00:00',
    updatedAt: '',
  );
  final docSub2 = AdminDocumentModel(
    id: 'doc-2',
    subjectId: 'sub-2',
    subjectName: sub2.name,
    subjectCode: sub2.code,
    fileName: 'giao_trinh_cnxh.pdf',
    totalPages: 30,
    fileSizeMb: 2.0,
    createdAt: '2026-12-11 08:00:00',
    updatedAt: '',
  );

  final les1Sub1 = AdminLessonModel(
    id: 'les-1',
    subjectId: 'sub-1',
    subjectName: sub1.name,
    subjectCode: sub1.code,
    documentId: 'doc-1',
    fileName: 'giao_trinh_triet.pdf',
    lessonNo: 1,
    title: 'Bài 1: Khái lược Triết học',
    createdAt: '',
  );
  final les2Sub1 = AdminLessonModel(
    id: 'les-2',
    subjectId: 'sub-1',
    subjectName: sub1.name,
    subjectCode: sub1.code,
    documentId: null,
    lessonNo: 2,
    title: 'Bài 2: Vật chất và ý thức',
    createdAt: '',
  );
  final les1Sub2 = AdminLessonModel(
    id: 'les-3',
    subjectId: 'sub-2',
    subjectName: sub2.name,
    subjectCode: sub2.code,
    documentId: 'doc-2',
    fileName: 'giao_trinh_cnxh.pdf',
    lessonNo: 1,
    title: 'Bài 1: Nhập môn CNXH',
    createdAt: '',
  );

  group('Shared PdfDropzoneField & Bidirectional Document-Lesson Selector Tests', () {
    testWidgets('TC-LINK-01: PdfDropzoneField tái sử dụng đúng cả 2 trạng thái (chưa chọn & đã chọn file)', (tester) async {
      bool removeCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdfDropzoneField(
              label: 'Tài liệu PDF',
              fileName: null,
              onFilePicked: ({required fileName, required fileBytes, required fileSizeBytes}) {},
            ),
          ),
        ),
      );

      expect(find.text('Kéo và thả file vào đây để đưa lên'), findsOneWidget);
      expect(find.text('Hoặc chọn đường dẫn cho file .pdf (tối đa 200 MB)'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdfDropzoneField(
              label: 'Tài liệu PDF',
              fileName: 'sample.pdf',
              existingFileSizeMb: 3.2,
              onFilePicked: ({required fileName, required fileBytes, required fileSizeBytes}) {},
              onRemoveFile: () => removeCalled = true,
            ),
          ),
        ),
      );

      expect(find.text('sample.pdf'), findsOneWidget);
      expect(find.text('3.2 MB'), findsOneWidget);
      expect(find.text('Đổi file'), findsOneWidget);
      await tester.tap(find.byTooltip('Gỡ file PDF này'));
      expect(removeCalled, isTrue);
    });

    testWidgets('TC-LINK-02: LessonDialog hiển thị danh sách PDF có sẵn lọc theo môn học và truyền selectedDocumentId khi lưu', (tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      String? savedDocumentId;
      String? savedTitle;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  LessonDialog.show(
                    ctx,
                    subjects: [sub1, sub2],
                    availableDocuments: [docSub1, docSub2],
                    onSave: ({
                      required title,
                      required subjectId,
                      required lessonNo,
                      selectedDocumentId,
                      fileBytes,
                      fileName,
                      removeFile = false,
                    }) async {
                      savedTitle = title;
                      savedDocumentId = selectedDocumentId;
                    },
                  );
                },
                child: const Text('Mở Dialog Bài học'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở Dialog Bài học'));
      await tester.pumpAndSettle();

      // Mặc định môn đầu tiên (sub1) -> chỉ hiện docSub1 trong dropdown PDF có sẵn
      expect(find.text('Chọn tài liệu PDF có sẵn'), findsOneWidget);
      expect(find.text('Kéo và thả file vào đây để đưa lên'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), 'Nhập môn');
      await tester.enterText(find.byType(TextFormField).at(1), '1');

      // Mở dropdown "Chọn tài liệu PDF có sẵn" (DropdownButtonFormField thứ 2)
      final docDropdown = find.byType(DropdownButtonFormField<String?>);
      await tester.tap(docDropdown);
      await tester.pumpAndSettle();

      expect(find.text('giao_trinh_triet.pdf (42 trang)'), findsWidgets);
      expect(find.text('giao_trinh_cnxh.pdf (30 trang)'), findsNothing);

      await tester.tap(find.text('giao_trinh_triet.pdf (42 trang)').last);
      await tester.pumpAndSettle();

      // Khi chọn PDF có sẵn, khung xem trước bên dưới hiển thị tên file ngay
      expect(find.text('giao_trinh_triet.pdf'), findsOneWidget);

      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      expect(savedTitle, 'Bài 1: Nhập môn');
      expect(savedDocumentId, 'doc-1');
    });

    testWidgets('TC-LINK-03: DocumentDialog dùng chung PdfDropzoneField và hiển thị danh sách bài học theo môn để gắn', (tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      List<String>? savedLessonIds;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  DocumentDialog.show(
                    ctx,
                    initialDocument: docSub1,
                    subjects: [sub1, sub2],
                    lessons: [les1Sub1, les2Sub1, les1Sub2],
                    onSave: ({
                      required subjectId,
                      customFileName,
                      fileBytes,
                      fileName,
                      required selectedLessonIds,
                    }) async {
                      savedLessonIds = selectedLessonIds;
                    },
                  );
                },
                child: const Text('Mở Dialog Tài liệu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở Dialog Tài liệu'));
      await tester.pumpAndSettle();

      // Dùng chung PdfDropzoneField (có nút Đổi file + hiển thị kích thước)
      expect(find.text('Đổi file'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PdfDropzoneField),
          matching: find.text('giao_trinh_triet.pdf'),
        ),
        findsOneWidget,
      );

      // Chỉ hiển thị 2 bài học thuộc sub1, không hiển thị bài của sub2
      expect(find.text('Bài học gắn tài liệu (theo môn học)'), findsOneWidget);
      expect(find.text('Bài 1: Khái lược Triết học'), findsOneWidget);
      expect(find.text('Bài 2: Vật chất và ý thức'), findsOneWidget);
      expect(find.text('Bài 1: Nhập môn CNXH'), findsNothing);

      // Bài 1 đã được check sẵn vì documentId == doc-1; tick thêm Bài 2
      await tester.tap(find.text('Bài 2: Vật chất và ý thức'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lưu tài liệu'));
      await tester.pumpAndSettle();

      expect(savedLessonIds, containsAll(['les-1', 'les-2']));
    });

    testWidgets('TC-LINK-04: AdminDocumentLibraryTable hiển thị số bài và tên bài đã gắn và Controller lọc đúng theo môn', (tester) async {
      final ctrl = AdminDocumentController();
      ctrl.documents.addAll([docSub1, docSub2]);
      ctrl.lessons.addAll([les2Sub1, les1Sub1, les1Sub2]);

      expect(ctrl.getDocumentsForSubject('sub-1').map((d) => d.id), ['doc-1']);
      expect(ctrl.getLessonsForSubject('sub-1').map((l) => l.id), ['les-1', 'les-2']);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminDocumentLibraryTable(
              documents: [docSub1],
              lessons: [les1Sub1],
              selectedItemIds: const {},
              onToggleItem: (_) {},
              onToggleSelectAll: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('1 bài học'), findsOneWidget);
      expect(find.text('Bài 1'), findsOneWidget);
    });
  });
}
