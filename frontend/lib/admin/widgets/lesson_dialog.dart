import 'package:flutter/material.dart';
import '../models/admin_document_model.dart';
import '../models/admin_lesson_model.dart';
import '../models/admin_subject_model.dart';
import 'pdf_dropzone_field.dart';

// =========================================================================================
// [TÊN FILE]: lesson_dialog.dart
// [VỊ TRÍ]: lib/admin/widgets/lesson_dialog.dart
// [TẦNG KIẾN TRÚC]: Dialog View (Presentation Layer - MVC)
// [MỤC ĐÍCH]:
// - Thêm mới / chỉnh sửa Bài học theo môn học.
// - Cho phép chọn tài liệu PDF có sẵn trên DB theo môn học hoặc tải file mới qua PdfDropzoneField.
// =========================================================================================

class LessonDialog extends StatefulWidget {
  final AdminLessonModel? initialLesson;
  final List<AdminSubjectModel> subjects;
  final List<AdminDocumentModel> availableDocuments;
  final Future<void> Function({
    required String title,
    required String subjectId,
    required int lessonNo,
    String? selectedDocumentId,
    List<int>? fileBytes,
    String? fileName,
    bool removeFile,
  }) onSave;

  const LessonDialog({
    super.key,
    this.initialLesson,
    required this.subjects,
    this.availableDocuments = const [],
    required this.onSave,
  });

  static Future<bool?> show(
    BuildContext context, {
    AdminLessonModel? initialLesson,
    required List<AdminSubjectModel> subjects,
    List<AdminDocumentModel> availableDocuments = const [],
    required Future<void> Function({
      required String title,
      required String subjectId,
      required int lessonNo,
      String? selectedDocumentId,
      List<int>? fileBytes,
      String? fileName,
      bool removeFile,
    }) onSave,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => LessonDialog(
        initialLesson: initialLesson,
        subjects: subjects,
        availableDocuments: availableDocuments,
        onSave: onSave,
      ),
    );
  }

  @override
  State<LessonDialog> createState() => _LessonDialogState();
}

class _LessonDialogState extends State<LessonDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _lessonNoController;
  late TextEditingController _titleController;
  String? _selectedSubjectId;
  String? _selectedExistingDocumentId;
  String? _selectedFileName;
  List<int>? _selectedFileBytes;
  int? _selectedFileSize;
  double? _selectedExistingSizeMb;
  bool _removedExistingFile = false;
  bool _isLoading = false;
  String? _errorMessage;

  bool get isEdit => widget.initialLesson != null;

  @override
  void initState() {
    super.initState();
    final int? initialLessonNo = widget.initialLesson?.lessonNo;
    _lessonNoController = TextEditingController(
      text: initialLessonNo != null && initialLessonNo > 0 ? initialLessonNo.toString() : '',
    );

    String cleanInitialTitle(String title) {
      return title.replaceFirst(RegExp(r'^Bài\s*\d+\s*[:.\-]?\s*', caseSensitive: false), '').trim();
    }

    _titleController = TextEditingController(
      text: widget.initialLesson != null ? cleanInitialTitle(widget.initialLesson!.title) : '',
    );
    _selectedSubjectId = widget.initialLesson?.subjectId;
    if (_selectedSubjectId == null && widget.subjects.isNotEmpty) {
      _selectedSubjectId = widget.subjects.first.id;
    }
    _selectedExistingDocumentId = widget.initialLesson?.documentId;
    _selectedFileName = widget.initialLesson?.fileName;
    _selectedExistingSizeMb = widget.initialLesson?.fileSizeMb;
  }

  @override
  void dispose() {
    _lessonNoController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSubjectId == null || _selectedSubjectId!.isEmpty) {
      setState(() => _errorMessage = 'Vui lòng chọn môn học!');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final lessonNo = int.parse(_lessonNoController.text.trim());
      final rawTitle = _titleController.text.trim();
      final cleanTitle = rawTitle.replaceFirst(RegExp(r'^Bài\s*\d+\s*[:.\-]?\s*', caseSensitive: false), '').trim();
      final formattedTitle = cleanTitle.isNotEmpty ? 'Bài $lessonNo: $cleanTitle' : 'Bài $lessonNo';

      final bool hasPickedNewFile = _selectedFileBytes != null;
      final bool hasSelectedExistingDoc =
          !hasPickedNewFile && _selectedExistingDocumentId != null;
      final bool removeFile = isEdit &&
          _removedExistingFile &&
          !hasPickedNewFile &&
          !hasSelectedExistingDoc;

      await widget.onSave(
        title: formattedTitle,
        subjectId: _selectedSubjectId!,
        lessonNo: lessonNo,
        selectedDocumentId: hasSelectedExistingDoc ? _selectedExistingDocumentId : null,
        fileBytes: _selectedFileBytes,
        fileName: hasPickedNewFile ? _selectedFileName : null,
        removeFile: removeFile,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceAll("Exception: ", "");
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
      ),
      backgroundColor: Colors.white,
      elevation: 16,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 32),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tiêu đề (đúng theo ảnh Web 1920 - 3 & 5)
                Text(
                  isEdit ? 'Sửa bài học' : 'Thêm bài học',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E2238),
                  ),
                ),
                const SizedBox(height: 24),

                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                  ),
                ],

                // 1. Tên bài học (để trên đầu theo yêu cầu)
                const Text(
                  'Tên bài học',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    hintText: 'Nhập nội dung bài học (vd: Khái lược về Triết học...)',
                    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Vui lòng nhập tên bài học';
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // 2. Hàng ngang gọn gàng: Số bài (nhỏ) + Môn học (rộng)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Trường Số bài: nhỏ gọn vừa vặn
                    SizedBox(
                      width: 140,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Số bài',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _lessonNoController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              prefixIcon: Padding(
                                padding: const EdgeInsets.only(left: 12, right: 8),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Text(
                                      'Bài',
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E2238)),
                                    ),
                                    SizedBox(width: 6),
                                    Text('|', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 16)),
                                  ],
                                ),
                              ),
                              prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                              hintText: '1, 2...',
                              hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Vui lòng nhập số thứ tự bài học';
                              }
                              if (!RegExp(r'^[0-9]+$').hasMatch(val.trim())) {
                                return 'Chỉ nhập số > 0';
                              }
                              final n = int.tryParse(val.trim());
                              if (n == null || n <= 0) {
                                return 'Chỉ nhập số > 0';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Trường Môn học: chiếm toàn bộ phần còn lại
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Môn học',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: widget.subjects.any((s) => s.id == _selectedSubjectId) ? _selectedSubjectId : null,
                            isExpanded: true,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                              ),
                            ),
                            items: widget.subjects.map((sub) {
                              return DropdownMenuItem<String>(
                                value: sub.id,
                                child: Text(sub.name, overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedSubjectId = val;
                                final stillExists = widget.availableDocuments.any(
                                  (d) => d.subjectId == val && d.id == _selectedExistingDocumentId,
                                );
                                if (!stillExists) {
                                  _selectedExistingDocumentId = null;
                                  if (_selectedFileBytes == null) {
                                    _selectedFileName = null;
                                    _selectedFileSize = null;
                                    _selectedExistingSizeMb = null;
                                    _removedExistingFile = isEdit;
                                  }
                                }
                              });
                            },
                            validator: (val) => val == null ? 'Vui lòng chọn môn học' : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 3. Chọn từ danh sách PDF có sẵn trên hệ thống (theo môn học)
                const Text(
                  'Chọn tài liệu PDF có sẵn',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                ),
                const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    final seenIds = <String>{};
                    final subjectDocs = widget.availableDocuments
                        .where((d) => d.subjectId == _selectedSubjectId && seenIds.add(d.id))
                        .toList();
                    final String? safeDocId =
                        subjectDocs.any((d) => d.id == _selectedExistingDocumentId)
                            ? _selectedExistingDocumentId
                            : null;

                    return DropdownButtonFormField<String?>(
                      key: ValueKey('lesson_doc_${_selectedSubjectId ?? "none"}_${safeDocId ?? "none"}'),
                      initialValue: safeDocId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFF1E2238), width: 1.5),
                        ),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            subjectDocs.isEmpty
                                ? 'Chưa có PDF có sẵn cho môn này'
                                : '-- Không chọn (tải mới / để trống) --',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
                          ),
                        ),
                        ...subjectDocs.map(
                          (doc) => DropdownMenuItem<String?>(
                            value: doc.id,
                            child: Text(
                              '${doc.fileName}${doc.totalPages != null ? " (${doc.totalPages} trang)" : ""}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: _isLoading
                          ? null
                          : (val) {
                              setState(() {
                                _errorMessage = null;
                                _selectedExistingDocumentId = val;
                                if (val != null) {
                                  final chosen = subjectDocs.where((d) => d.id == val).firstOrNull;
                                  _selectedFileName = chosen?.fileName;
                                  _selectedFileBytes = null;
                                  _selectedFileSize = null;
                                  _selectedExistingSizeMb = chosen?.fileSizeMb;
                                  _removedExistingFile = false;
                                } else if (_selectedFileBytes == null) {
                                  _selectedFileName = null;
                                  _selectedFileSize = null;
                                  _selectedExistingSizeMb = null;
                                  _removedExistingFile = isEdit;
                                }
                              });
                            },
                    );
                  },
                ),
                const SizedBox(height: 18),

                // 4. Widget kéo thả / chọn file PDF dùng chung với DocumentDialog
                PdfDropzoneField(
                  label: 'Tài liệu',
                  fileName: _selectedFileName,
                  fileSizeBytes: _selectedFileBytes != null ? _selectedFileSize : null,
                  existingFileSizeMb: _selectedExistingSizeMb,
                  enabled: !_isLoading,
                  onFilePicked: ({
                    required fileName,
                    required fileBytes,
                    required fileSizeBytes,
                  }) {
                    setState(() {
                      _errorMessage = null;
                      _selectedFileName = fileName;
                      _selectedFileBytes = fileBytes;
                      _selectedFileSize = fileSizeBytes;
                      _selectedExistingDocumentId = null;
                      _selectedExistingSizeMb = null;
                      _removedExistingFile = false;
                    });
                  },
                  onRemoveFile: () {
                    setState(() {
                      _selectedFileName = null;
                      _selectedFileBytes = null;
                      _selectedFileSize = null;
                      _selectedExistingDocumentId = null;
                      _selectedExistingSizeMb = null;
                      _removedExistingFile = true;
                    });
                  },
                  onError: (msg) => setState(() => _errorMessage = msg),
                ),
              const SizedBox(height: 32),

              // 2 Nút hành động
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E2238),
                      side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Hủy', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 14),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E2238), // Nút xanh đen chuẩn ảnh
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Lưu', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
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
