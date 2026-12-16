import 'package:flutter/material.dart';
import '../../utils/lesson_title_helper.dart';
import '../models/admin_document_model.dart';
import '../models/admin_lesson_model.dart';
import '../models/admin_subject_model.dart';
import 'pdf_dropzone_field.dart';

// =========================================================================================
// [TÊN FILE]: document_dialog.dart
// [VỊ TRÍ]: lib/admin/widgets/document_dialog.dart
// [TẦNG KIẾN TRÚC]: Dialog View (Presentation Layer - MVC)
// [MỤC ĐÍCH]:
// - Thêm mới / chỉnh sửa tài liệu PDF trong thư viện theo môn học.
// - Tái sử dụng widget PdfDropzoneField (kéo thả & xem trước file) chung với LessonDialog.
// - Cho phép chọn/gỡ trực tiếp danh sách bài học thuộc môn đã chọn để gắn tài liệu PDF.
// =========================================================================================

class DocumentDialog extends StatefulWidget {
  final AdminDocumentModel? initialDocument;
  final List<AdminSubjectModel> subjects;
  final List<AdminLessonModel> lessons;
  final Future<void> Function({
    required String subjectId,
    String? customFileName,
    List<int>? fileBytes,
    String? fileName,
    required List<String> selectedLessonIds,
  }) onSave;

  const DocumentDialog({
    super.key,
    this.initialDocument,
    required this.subjects,
    this.lessons = const [],
    required this.onSave,
  });

  static Future<bool?> show(
    BuildContext context, {
    AdminDocumentModel? initialDocument,
    required List<AdminSubjectModel> subjects,
    List<AdminLessonModel> lessons = const [],
    required Future<void> Function({
      required String subjectId,
      String? customFileName,
      List<int>? fileBytes,
      String? fileName,
      required List<String> selectedLessonIds,
    }) onSave,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => DocumentDialog(
        initialDocument: initialDocument,
        subjects: subjects,
        lessons: lessons,
        onSave: onSave,
      ),
    );
  }

  @override
  State<DocumentDialog> createState() => _DocumentDialogState();
}

class _DocumentDialogState extends State<DocumentDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _fileNameController;
  String? _selectedSubjectId;
  String? _pickedFileName;
  List<int>? _pickedFileBytes;
  int? _pickedFileSize;
  final Set<String> _selectedLessonIds = {};
  bool _isLoading = false;
  String? _errorMessage;

  bool get isEdit => widget.initialDocument != null;

  @override
  void initState() {
    super.initState();
    _fileNameController = TextEditingController(text: widget.initialDocument?.fileName ?? '');
    _selectedSubjectId = widget.initialDocument?.subjectId;
    if (_selectedSubjectId == null && widget.subjects.isNotEmpty) {
      _selectedSubjectId = widget.subjects.first.id;
    }
    _pickedFileName = widget.initialDocument?.fileName;
    if (isEdit) {
      _selectedLessonIds.addAll(
        widget.lessons
            .where((l) =>
                l.documentId == widget.initialDocument!.id &&
                l.subjectId == _selectedSubjectId)
            .map((l) => l.id),
      );
    }
  }

  @override
  void dispose() {
    _fileNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSubjectId == null || _selectedSubjectId!.isEmpty) {
      setState(() => _errorMessage = 'Vui lòng chọn môn học!');
      return;
    }
    if (!isEdit && (_pickedFileBytes == null || _pickedFileName == null)) {
      setState(() => _errorMessage = 'Vui lòng chọn file PDF tài liệu!');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(
        subjectId: _selectedSubjectId!,
        customFileName: _fileNameController.text.trim().isEmpty
            ? null
            : _fileNameController.text.trim(),
        fileBytes: _pickedFileBytes,
        fileName: _pickedFileName,
        selectedLessonIds: _selectedLessonIds.toList(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectLessons = widget.lessons
        .where((l) => l.subjectId == _selectedSubjectId)
        .toList()
      ..sort((a, b) => a.lessonNo.compareTo(b.lessonNo));

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isEdit ? 'Chỉnh sửa tài liệu PDF' : 'Thêm tài liệu PDF mới',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E2238),
                  ),
                ),
                const SizedBox(height: 16),

                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13),
                    ),
                  ),
                ],

                DropdownButtonFormField<String>(
                  initialValue: widget.subjects.any((s) => s.id == _selectedSubjectId)
                      ? _selectedSubjectId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Thuộc môn học *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: widget.subjects
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text('${s.code} - ${s.name}', overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: _isLoading
                      ? null
                      : (val) {
                          setState(() {
                            _selectedSubjectId = val;
                            final validIds = widget.lessons
                                .where((l) => l.subjectId == val)
                                .map((l) => l.id)
                                .toSet();
                            _selectedLessonIds.removeWhere((id) => !validIds.contains(id));
                          });
                        },
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _fileNameController,
                  decoration: InputDecoration(
                    labelText: 'Tên hiển thị tài liệu (tùy chọn)',
                    hintText: 'VD: Giao_trinh_Triet_hoc.pdf',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 18),

                // Widget kéo thả / xem trước PDF dùng chung với LessonDialog
                PdfDropzoneField(
                  label: isEdit ? 'Tệp PDF tài liệu' : 'Tệp PDF tài liệu *',
                  fileName: _pickedFileName,
                  fileSizeBytes: _pickedFileBytes != null ? _pickedFileSize : null,
                  existingFileSizeMb:
                      _pickedFileBytes == null ? widget.initialDocument?.fileSizeMb : null,
                  defaultSubtitle: 'Tệp PDF hiện có trên hệ thống',
                  enabled: !_isLoading,
                  onFilePicked: ({
                    required fileName,
                    required fileBytes,
                    required fileSizeBytes,
                  }) {
                    setState(() {
                      _errorMessage = null;
                      _pickedFileName = fileName;
                      _pickedFileBytes = fileBytes;
                      _pickedFileSize = fileSizeBytes;
                      if (_fileNameController.text.trim().isEmpty) {
                        _fileNameController.text = fileName;
                      }
                    });
                  },
                  onRemoveFile: _pickedFileBytes != null
                      ? () {
                          setState(() {
                            _pickedFileBytes = null;
                            _pickedFileSize = null;
                            _pickedFileName =
                                isEdit ? widget.initialDocument?.fileName : null;
                          });
                        }
                      : null,
                  onError: (msg) => setState(() => _errorMessage = msg),
                ),
                const SizedBox(height: 18),

                // Danh sách bài học thuộc môn đã chọn
                const Text(
                  'Bài học gắn tài liệu (theo môn học)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E2238),
                  ),
                ),
                const SizedBox(height: 8),
                if (subjectLessons.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Text(
                      'Môn học này chưa có bài học nào để gắn.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  )
                else
                  Material(
                    color: const Color(0xFFF8FAFC),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 190),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: subjectLessons.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: Color(0xFFE2E8F0)),
                        itemBuilder: (context, index) {
                          final lesson = subjectLessons[index];
                          final checked = _selectedLessonIds.contains(lesson.id);
                          final linkedToOtherDoc = lesson.documentId != null &&
                              lesson.documentId != widget.initialDocument?.id;

                          return CheckboxListTile(
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: checked,
                            onChanged: _isLoading
                                ? null
                                : (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedLessonIds.add(lesson.id);
                                      } else {
                                        _selectedLessonIds.remove(lesson.id);
                                      }
                                    });
                                  },
                            title: Text(
                              LessonTitleHelper.format(lesson.lessonNo, lesson.title),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E2238),
                              ),
                            ),
                            subtitle: linkedToOtherDoc
                                ? Text(
                                    'Đang gắn: ${lesson.fileName ?? "PDF khác"} (sẽ thay thế nếu chọn)',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFFD97706),
                                    ),
                                  )
                                : null,
                          );
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 22),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isLoading ? null : () => Navigator.of(context).pop(false),
                      child: const Text('Hủy', style: TextStyle(color: Color(0xFF64748B))),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E2238),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Lưu tài liệu'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
