import 'package:flutter/material.dart';
import '../controllers/admin_document_controller.dart';
import '../widgets/admin_document_lesson_table.dart';
import '../widgets/admin_document_library_table.dart';
import '../widgets/admin_document_subject_table.dart';
import '../widgets/admin_hover_button.dart';
import '../widgets/admin_responsive_toolbar.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/delete_confirm_dialog.dart';
import '../widgets/document_dialog.dart';
import '../widgets/lesson_dialog.dart';
import '../widgets/subject_dialog.dart';
import '../../utils/app_toast.dart';

// =========================================================================================
// [TÊN FILE: admin_document_screen.dart]
// [VỊ TRÍ]: lib/admin/screens/admin_document_screen.dart
// [MỤC ĐÍCH]: Màn hình Quản trị Tài liệu & Thư viện (View trong mô hình MVC).
// - Đã tách toàn bộ State, logic nghiệp vụ, gọi API sang AdminDocumentController.
// - File chỉ giữ lại hiển thị UI, các dialog tương tác và các bảng con tái sử dụng.
// =========================================================================================

class AdminDocumentScreen extends StatefulWidget {
  const AdminDocumentScreen({super.key});

  @override
  State<AdminDocumentScreen> createState() => _AdminDocumentScreenState();
}

class _AdminDocumentScreenState extends State<AdminDocumentScreen> {
  final AdminDocumentController _controller = AdminDocumentController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.loadAllData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    _searchController.clear();
    _controller.setSubTab(index);
  }

  void _showToast(String message, {bool isError = false}) {
    AppToast.show(context, message, isError: isError);
  }

  String get _currentTypeName {
    if (_controller.isLessonTab) return 'bài học';
    if (_controller.isSubjectTab) return 'môn học';
    return 'tài liệu';
  }

  // Action: Thêm
  Future<void> _handleAdd() async {
    final typeName = _currentTypeName;

    if (_controller.isLessonTab) {
      final result = await LessonDialog.show(
        context,
        subjects: _controller.subjects,
        availableDocuments: _controller.documents,
        onSave: ({
          required title,
          required subjectId,
          required lessonNo,
          selectedDocumentId,
          fileBytes,
          fileName,
          removeFile = false,
        }) async {
          await _controller.createLesson(
            title: title,
            subjectId: subjectId,
            lessonNo: lessonNo,
            selectedDocumentId: selectedDocumentId,
            fileBytes: fileBytes,
            fileName: fileName,
            currentKeyword: _searchController.text,
          );
        },
      );
      if (result == true && mounted) {
        _showToast('Đã thêm $typeName thành công!');
      }
    } else if (_controller.isSubjectTab) {
      final result = await SubjectDialog.show(
        context,
        onSave: (code, name, displayOrder) async {
          await _controller.createSubject(
            code: code,
            name: name,
            displayOrder: displayOrder,
            currentKeyword: _searchController.text,
          );
        },
      );
      if (result == true && mounted) {
        _showToast('Đã thêm $typeName thành công!');
      }
    } else {
      final result = await DocumentDialog.show(
        context,
        subjects: _controller.subjects,
        lessons: _controller.lessons,
        onSave: ({
          required subjectId,
          customFileName,
          fileBytes,
          fileName,
          required selectedLessonIds,
        }) async {
          if (fileBytes == null || fileName == null) {
            throw Exception('Vui lòng chọn file PDF tài liệu!');
          }
          await _controller.createDocument(
            subjectId: subjectId,
            fileBytes: fileBytes,
            fileName: fileName,
            customFileName: customFileName,
            selectedLessonIds: selectedLessonIds,
            currentKeyword: _searchController.text,
          );
        },
      );
      if (result == true && mounted) {
        _showToast('Đã thêm $typeName thành công!');
      }
    }
  }

  // Action: Sửa
  Future<void> _handleEdit() async {
    final String selectedId;
    try {
      selectedId = _controller.getSingleSelectedIdForEdit();
    } catch (e) {
      _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
      return;
    }

    final typeName = _currentTypeName;

    if (_controller.isLessonTab) {
      final lesson = _controller.lessons.where((l) => l.id == selectedId).firstOrNull;
      if (lesson == null) {
        _showToast('Không tìm thấy $typeName đã chọn!', isError: true);
        return;
      }
      final result = await LessonDialog.show(
        context,
        subjects: _controller.subjects,
        availableDocuments: _controller.documents,
        initialLesson: lesson,
        onSave: ({
          required title,
          required subjectId,
          required lessonNo,
          selectedDocumentId,
          fileBytes,
          fileName,
          removeFile = false,
        }) async {
          await _controller.updateLesson(
            id: lesson.id,
            title: title,
            subjectId: subjectId,
            lessonNo: lessonNo,
            selectedDocumentId: selectedDocumentId,
            fileBytes: fileBytes,
            fileName: fileName,
            removeFile: removeFile,
            currentKeyword: _searchController.text,
          );
        },
      );
      if (result == true && mounted) {
        _showToast('Đã cập nhật $typeName thành công!');
      }
    } else if (_controller.isSubjectTab) {
      final subject = _controller.subjects.where((s) => s.id == selectedId).firstOrNull;
      if (subject == null) {
        _showToast('Không tìm thấy $typeName đã chọn!', isError: true);
        return;
      }
      final result = await SubjectDialog.show(
        context,
        initialSubject: subject,
        onSave: (code, name, displayOrder) async {
          await _controller.updateSubject(
            id: subject.id,
            code: code,
            name: name,
            displayOrder: displayOrder,
            currentKeyword: _searchController.text,
          );
        },
      );
      if (result == true && mounted) {
        _showToast('Đã cập nhật $typeName thành công!');
      }
    } else {
      final doc = _controller.documents.where((d) => d.id == selectedId).firstOrNull;
      if (doc == null) {
        _showToast('Không tìm thấy $typeName đã chọn!', isError: true);
        return;
      }
      final result = await DocumentDialog.show(
        context,
        initialDocument: doc,
        subjects: _controller.subjects,
        lessons: _controller.lessons,
        onSave: ({
          required subjectId,
          customFileName,
          fileBytes,
          fileName,
          required selectedLessonIds,
        }) async {
          await _controller.updateDocument(
            id: doc.id,
            subjectId: subjectId,
            customFileName: customFileName,
            fileBytes: fileBytes,
            fileName: fileName,
            selectedLessonIds: selectedLessonIds,
            currentKeyword: _searchController.text,
          );
        },
      );
      if (result == true && mounted) {
        _showToast('Đã cập nhật $typeName thành công!');
      }
    }
  }

  // Action: Xóa
  Future<void> _handleDelete() async {
    final count = _controller.selectedItemIds.length;
    final typeName = _currentTypeName;

    if (count == 0) {
      _showToast('Vui lòng chọn ít nhất 1 $typeName để xóa!', isError: true);
      return;
    }

    final confirmed = await DeleteConfirmDialog.show(
      context,
      title: 'Xác nhận xóa',
      message: 'Bạn có chắc chắn muốn xóa $count $typeName đã chọn?\nThao tác này không thể hoàn tác.',
    );

    if (confirmed == true) {
      try {
        await _controller.deleteSelectedItems(currentKeyword: _searchController.text);
        if (!mounted) return;
        _showToast('Đã xóa thành công $count $typeName!');
      } catch (e) {
        if (!mounted) return;
        _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final isLessonTab = _controller.isLessonTab;
        final isSubjectTab = _controller.isSubjectTab;

        final isCompact = MediaQuery.sizeOf(context).width < 900;

        return Container(
          color: const Color(0xFFF3F4F6),
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 16 : 40,
            vertical: isCompact ? 20 : 32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Tiêu đề lớn & Phụ đề + Bộ đếm
              AdminPageHeader(
                title: 'Quản trị học liệu',
                subtitle: 'Quản lý môn học, danh sách bài học và thư viện tài liệu PDF',
                countLabel: isLessonTab
                    ? '${_controller.lessons.length} bài học'
                    : (isSubjectTab
                        ? '${_controller.subjects.length} môn học'
                        : '${_controller.documents.length} tài liệu'),
              ),
              const SizedBox(height: 24),

              // 2. Ba SubTab gạch dưới có hiệu ứng hover: Bài học | Môn học | Tài liệu PDF
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _HoverUnderlineTab(
                      index: 0,
                      title: 'Bài học',
                      icon: Icons.menu_book_outlined,
                      isSelected: _controller.selectedSubTab == 0,
                      onTap: () => _onTabChanged(0),
                    ),
                    const SizedBox(width: 28),
                    _HoverUnderlineTab(
                      index: 1,
                      title: 'Môn học',
                      icon: Icons.school_outlined,
                      isSelected: _controller.selectedSubTab == 1,
                      onTap: () => _onTabChanged(1),
                    ),
                    const SizedBox(width: 28),
                    _HoverUnderlineTab(
                      index: 2,
                      title: 'Tài liệu PDF',
                      icon: Icons.picture_as_pdf_outlined,
                      isSelected: _controller.selectedSubTab == 2,
                      onTap: () => _onTabChanged(2),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1.5, color: Color(0xFFCBD5E1)),
              const SizedBox(height: 20),

              // 3. Toolbar responsive
              AdminResponsiveToolbar(
                actions: [
                  AdminHoverButton(
                    onTap: _handleAdd,
                    icon: Icons.add,
                    label: isLessonTab
                        ? 'Thêm bài học'
                        : (isSubjectTab ? 'Thêm môn học' : 'Thêm tài liệu'),
                    textColor: Colors.white,
                    backgroundColor: const Color(0xFF1E2238),
                    hoverBackgroundColor: const Color(0xFF334155),
                    borderColor: const Color(0xFF1E2238),
                    hoverBorderColor: const Color(0xFF334155),
                  ),
                  AdminHoverButton(
                    onTap: _handleEdit,
                    icon: Icons.edit_outlined,
                    label: 'Sửa',
                    textColor: const Color(0xFF1E2238),
                    backgroundColor: Colors.white,
                    hoverBackgroundColor: const Color(0xFFF1F5F9),
                    borderColor: const Color(0xFFCBD5E1),
                    hoverBorderColor: const Color(0xFF94A3B8),
                  ),
                  AdminHoverButton(
                    onTap: _handleDelete,
                    icon: Icons.delete_outline,
                    label: 'Xóa',
                    textColor: const Color(0xFFDC2626),
                    backgroundColor: Colors.white,
                    hoverBackgroundColor: const Color(0xFFFEF2F2),
                    borderColor: const Color(0xFFFECACA),
                    hoverBorderColor: const Color(0xFFEF4444),
                    hoverTextColor: const Color(0xFFB91C1C),
                  ),
                ],
                searchBar: AdminSearchBar(
                  controller: _searchController,
                  hintText: isLessonTab
                      ? 'Tìm kiếm theo tên bài học...'
                      : (isSubjectTab
                          ? 'Tìm kiếm theo tên hoặc mã môn học...'
                          : 'Tìm kiếm theo tên file tài liệu...'),
                  onSearch: (kw) => _controller.reloadCurrentTab(keyword: kw),
                  onClear: () => _controller.reloadCurrentTab(),
                ),
                filter: (isLessonTab || _controller.isDocumentTab)
                    ? AdminFilterDropdown<String>(
                        value: _controller.subjects.any((s) => s.id == _controller.selectedSubjectFilter)
                            ? _controller.selectedSubjectFilter
                            : null,
                        hintText: 'Môn học: tất cả',
                        items: [
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('Môn học: tất cả'),
                          ),
                          ..._controller.subjects.map(
                            (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                          ),
                        ],
                        onChanged: (val) {
                          _controller.setSubjectFilter(val, currentKeyword: _searchController.text);
                        },
                      )
                    : null,
              ),
              const SizedBox(height: 20),

              // 4. Bảng dữ liệu tương ứng theo Tab
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: _controller.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _controller.errorMessage != null
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(_controller.errorMessage!, style: const TextStyle(color: Colors.red)),
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                    onPressed: () => _controller.reloadCurrentTab(keyword: _searchController.text),
                                    child: const Text('Thử lại'),
                                  ),
                                ],
                              ),
                            )
                          : AdminHorizontalScrollTable(
                              minWidth: 640,
                              child: isLessonTab
                                  ? AdminDocumentLessonTable(
                                      lessons: _controller.lessons,
                                      selectedItemIds: _controller.selectedItemIds,
                                      fileSizesCache: _controller.fileSizesCache,
                                      onToggleItem: (id) => _controller.toggleItem(id),
                                      onToggleSelectAll: (val) => _controller.toggleSelectAll(val),
                                    )
                                  : (isSubjectTab
                                      ? AdminDocumentSubjectTable(
                                          subjects: _controller.subjects,
                                          selectedItemIds: _controller.selectedItemIds,
                                          onToggleItem: (id) => _controller.toggleItem(id),
                                          onToggleSelectAll: (val) => _controller.toggleSelectAll(val),
                                        )
                                      : AdminDocumentLibraryTable(
                                          documents: _controller.documents,
                                          lessons: _controller.lessons,
                                          selectedItemIds: _controller.selectedItemIds,
                                          onToggleItem: (id) => _controller.toggleItem(id),
                                          onToggleSelectAll: (val) => _controller.toggleSelectAll(val),
                                        )),
                            ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HoverUnderlineTab extends StatefulWidget {
  final int index;
  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _HoverUnderlineTab({
    required this.index,
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_HoverUnderlineTab> createState() => _HoverUnderlineTabState();
}

class _HoverUnderlineTabState extends State<_HoverUnderlineTab> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isSelected;
    // Khi tab đang active: màu đậm 0xFF1E2238.
    // Khi tab không active: bình thường là xám 0xFF64748B, khi hover sáng lên thành 0xFF1E2238.
    final color = active
        ? const Color(0xFF1E2238)
        : (_isHovered ? const Color(0xFF1E2238) : const Color(0xFF64748B));

    // Tab đang active ("đang sáng"): khi rê chuột vào thì giảm opacity xuống 0.65.
    final double opacity = (active && _isHovered) ? 0.65 : 1.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: opacity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<Color?>(
                      duration: const Duration(milliseconds: 150),
                      tween: ColorTween(begin: color, end: color),
                      builder: (context, animatedColor, _) => Icon(
                        widget.icon,
                        size: 20,
                        color: animatedColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 150),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: active ? FontWeight.bold : FontWeight.w600,
                        color: color,
                      ),
                      child: Text(widget.title),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              // Thanh gạch dưới: chỉ hiển thị ở tab đang được chọn (active)
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 3,
                width: 90,
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF1E2238) : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
