import 'package:flutter/material.dart';
import '../controllers/admin_document_controller.dart';
import '../widgets/admin_document_lesson_table.dart';
import '../widgets/admin_document_subject_table.dart';
import '../widgets/admin_hover_button.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/delete_confirm_dialog.dart';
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

  // Action: Thêm
  Future<void> _handleAdd() async {
    final isLesson = _controller.isLessonTab;
    final typeName = isLesson ? 'bài học' : 'môn học';

    if (isLesson) {
      final result = await LessonDialog.show(
        context,
        subjects: _controller.subjects,
        onSave: ({required title, required subjectId, required lessonNo, fileBytes, fileName, removeFile = false}) async {
          await _controller.createLesson(
            title: title,
            subjectId: subjectId,
            lessonNo: lessonNo,
            fileBytes: fileBytes,
            fileName: fileName,
            currentKeyword: _searchController.text,
          );
        },
      );
      if (result == true && mounted) {
        _showToast('Đã thêm $typeName thành công!');
      }
    } else {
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

    final isLesson = _controller.isLessonTab;
    final typeName = isLesson ? 'bài học' : 'môn học';

    if (isLesson) {
      final lesson = _controller.lessons.where((l) => l.id == selectedId).firstOrNull;
      if (lesson == null) {
        _showToast('Không tìm thấy $typeName đã chọn!', isError: true);
        return;
      }
      final result = await LessonDialog.show(
        context,
        subjects: _controller.subjects,
        initialLesson: lesson,
        onSave: ({required title, required subjectId, required lessonNo, fileBytes, fileName, removeFile = false}) async {
          await _controller.updateLesson(
            id: lesson.id,
            title: title,
            subjectId: subjectId,
            lessonNo: lessonNo,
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
    } else {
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
    }
  }

  // Action: Xóa
  Future<void> _handleDelete() async {
    final count = _controller.selectedItemIds.length;
    final typeName = _controller.isLessonTab ? 'bài học' : 'môn học';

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

        return Container(
          color: const Color(0xFFF3F4F6),
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Tiêu đề lớn & Phụ đề + Bộ đếm (chuẩn màu & vị trí như Quản trị tài khoản)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quản trị tài liệu',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2238),
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Quản lý môn học, danh sách bài học và tài liệu PDF đính kèm',
                        style: TextStyle(fontSize: 15, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  Text(
                    isLessonTab
                        ? '${_controller.lessons.length} bài học'
                        : '${_controller.subjects.length} môn học',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 2. Hai SubTab gạch dưới có hiệu ứng hover: Bài học | Môn học
              Row(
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
                ],
              ),
              const Divider(height: 1, thickness: 1.5, color: Color(0xFFCBD5E1)),
              const SizedBox(height: 20),

              // 3. Toolbar: Các nút Thêm/Sửa/Xóa + Tìm kiếm thông minh + Dropdown lọc
              Row(
                children: [
                  AdminHoverButton(
                    onTap: _handleAdd,
                    icon: Icons.add,
                    label: isLessonTab ? 'Thêm bài học' : 'Thêm môn học',
                    textColor: Colors.white,
                    backgroundColor: const Color(0xFF1E2238),
                    hoverBackgroundColor: const Color(0xFF334155),
                    borderColor: const Color(0xFF1E2238),
                    hoverBorderColor: const Color(0xFF334155),
                  ),
                  const SizedBox(width: 10),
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
                  const SizedBox(width: 10),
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
                  const Spacer(),

                  // Ô Tìm kiếm tái sử dụng AdminSearchBar có Debounce tự động
                  SizedBox(
                    width: 320,
                    child: AdminSearchBar(
                      controller: _searchController,
                      hintText: isLessonTab ? 'Tìm kiếm theo tên bài học...' : 'Tìm kiếm theo tên hoặc mã môn học...',
                      onSearch: (kw) => _controller.reloadCurrentTab(keyword: kw),
                      onClear: () => _controller.reloadCurrentTab(),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Bộ lọc Môn học (chỉ hiển thị ở Tab Bài học)
                  if (isLessonTab) ...[
                    Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFF94A3B8), width: 1.5),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _controller.subjects.any((s) => s.id == _controller.selectedSubjectFilter)
                              ? _controller.selectedSubjectFilter
                              : null,
                          hint: const Text('Môn học: tất cả', style: TextStyle(fontSize: 14, color: Color(0xFF475569))),
                          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF475569)),
                          items: [
                            const DropdownMenuItem<String>(
                              value: null,
                              child: Text('Môn học: tất cả'),
                            ),
                            ..._controller.subjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))),
                          ],
                          onChanged: (val) {
                            _controller.setSubjectFilter(val, currentKeyword: _searchController.text);
                          },
                        ),
                      ),
                    ),
                  ],
                ],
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
                          : isLessonTab
                              ? AdminDocumentLessonTable(
                                  lessons: _controller.lessons,
                                  selectedItemIds: _controller.selectedItemIds,
                                  fileSizesCache: _controller.fileSizesCache,
                                  onToggleItem: (id) => _controller.toggleItem(id),
                                  onToggleSelectAll: (val) => _controller.toggleSelectAll(val),
                                )
                              : AdminDocumentSubjectTable(
                                  subjects: _controller.subjects,
                                  selectedItemIds: _controller.selectedItemIds,
                                  onToggleItem: (id) => _controller.toggleItem(id),
                                  onToggleSelectAll: (val) => _controller.toggleSelectAll(val),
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
