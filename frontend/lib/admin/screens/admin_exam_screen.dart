import 'package:flutter/material.dart';
import '../controllers/admin_exam_controller.dart';
import '../widgets/admin_hover_button.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/delete_confirm_dialog.dart';
import 'admin_exam_form_screen.dart';
import '../../utils/app_toast.dart';

class AdminExamScreen extends StatefulWidget {
  const AdminExamScreen({super.key});

  @override
  State<AdminExamScreen> createState() => _AdminExamScreenState();
}

class _AdminExamScreenState extends State<AdminExamScreen> {
  final AdminExamController _controller = AdminExamController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.loadInitialData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showToast(String message, {bool isError = false}) {
    AppToast.show(context, message, isError: isError);
  }

  // Hành động Thêm mới đề thi (Mở trang toàn màn hình)
  Future<void> _handleAdd() async {
    final result = await AdminExamFormScreen.open(
      context,
      subjects: _controller.subjects,
      lessons: _controller.lessons,
      onSave: ({
        required title,
        required subjectId,
        required timeLimit,
        required questions,
      }) async {
        await _controller.createExam(
          title: title,
          subjectId: subjectId,
          timeLimit: timeLimit,
          questions: questions,
          currentKeyword: _searchController.text,
        );
      },
    );
    if (result == true && mounted) {
      _showToast('Đã thêm đề thi thành công!');
    }
  }

  // Hành động Chỉnh sửa đề thi (Mở trang toàn màn hình)
  Future<void> _handleEdit() async {
    final String selectedId;
    try {
      selectedId = _controller.getSingleSelectedIdForEdit();
    } catch (e) {
      _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
      return;
    }

    try {
      // Tải chi tiết câu hỏi & đáp án của đề thi
      final examDetail = await _controller.getExamDetail(selectedId);
      if (!mounted) return;

      final result = await AdminExamFormScreen.open(
        context,
        initialExam: examDetail,
        subjects: _controller.subjects,
        lessons: _controller.lessons,
        onSave: ({
          required title,
          required subjectId,
          required timeLimit,
          required questions,
        }) async {
          await _controller.updateExam(
            id: selectedId,
            title: title,
            subjectId: subjectId,
            timeLimit: timeLimit,
            questions: questions,
            currentKeyword: _searchController.text,
          );
        },
      );
      if (result == true && mounted) {
        _showToast('Đã cập nhật đề thi thành công!');
      }
    } catch (e) {
      if (!mounted) return;
      _showToast(e.toString().replaceAll("Exception: ", ""), isError: true);
    }
  }

  // Hành động Xóa đề thi (tái sử dụng DeleteConfirmDialog)
  Future<void> _handleDelete() async {
    final count = _controller.selectedExamIds.length;
    if (count == 0) {
      _showToast('Vui lòng chọn ít nhất 1 đề thi để xóa!', isError: true);
      return;
    }

    final confirmed = await DeleteConfirmDialog.show(
      context,
      title: 'Xóa đề thi',
      message: 'Bạn có chắc chắn muốn xóa $count đề thi đã chọn?\nToàn bộ câu hỏi thuộc đề này sẽ bị gỡ bỏ.\nThao tác này không thể hoàn tác.',
    );

    if (confirmed == true) {
      try {
        await _controller.deleteSelectedExams(currentKeyword: _searchController.text);
        if (!mounted) return;
        _showToast('Đã xóa thành công $count đề thi!');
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
        final exams = _controller.exams;
        final isAllSelected = _controller.selectedExamIds.length == exams.length && exams.isNotEmpty;

        return Container(
          color: const Color(0xFFF3F4F6),
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header: Tiêu đề + Phụ đề + Bộ đếm số đề thi góc phải (Web 1920 – 16)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quản trị đề thi',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2238),
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Đề thi trắc nghiệm và câu hỏi theo từng môn học',
                        style: TextStyle(fontSize: 15, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    '${_controller.totalExamsCount} đề thi',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 2. Tab Đề trắc nghiệm
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.list_alt_rounded, size: 20, color: Color(0xFF1E2238)),
                      SizedBox(width: 8),
                      Text(
                        'Đề trắc nghiệm',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2238),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 140,
                    height: 3,
                    color: const Color(0xFF1E2238),
                  ),
                ],
              ),
              const Divider(height: 1, thickness: 1.5, color: Color(0xFFCBD5E1)),
              const SizedBox(height: 20),

              // 3. Toolbar: Nút Thêm, Sửa, Xóa + Search bar + Filter môn học (Web 1920 – 16)
              Row(
                children: [
                  // Nút Thêm
                  AdminHoverButton(
                    onTap: _handleAdd,
                    icon: Icons.add,
                    label: 'Thêm',
                    textColor: Colors.white,
                    backgroundColor: const Color(0xFF1E2238),
                    hoverBackgroundColor: const Color(0xFF334155),
                    borderColor: const Color(0xFF1E2238),
                    hoverBorderColor: const Color(0xFF334155),
                  ),
                  const SizedBox(width: 10),

                  // Nút Sửa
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

                  // Nút Xóa (màu đỏ)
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

                  // Ô Tìm kiếm (tái sử dụng AdminSearchBar)
                  SizedBox(
                    width: 320,
                    child: AdminSearchBar(
                      controller: _searchController,
                      hintText: 'Tìm kiếm theo môn, đề thi...',
                      onSearch: (kw) => _controller.reloadExams(keyword: kw),
                      onClear: () => _controller.reloadExams(),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Bộ lọc môn học
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFF94A3B8), width: 1.5),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: _controller.subjects.any((s) => s.id == _controller.selectedSubjectFilter)
                            ? _controller.selectedSubjectFilter
                            : null,
                        hint: const Text('Môn học: Tất cả', style: TextStyle(fontSize: 14, color: Color(0xFF475569))),
                        icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF475569)),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Môn học: Tất cả'),
                          ),
                          ..._controller.subjects.map(
                            (s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.name)),
                          ),
                        ],
                        onChanged: (val) {
                          _controller.setSubjectFilter(val, currentKeyword: _searchController.text);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 4. Bảng danh sách đề thi (Web 1920 – 16)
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
                                    onPressed: () => _controller.reloadExams(),
                                    child: const Text('Thử lại'),
                                  ),
                                ],
                              ),
                            )
                          : exams.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Chưa có đề thi nào trong danh sách.',
                                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16),
                                  ),
                                )
                              : Column(
                                  children: [
                                    // Header bảng
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                      decoration: const BoxDecoration(
                                        border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                                      ),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 40,
                                            child: Checkbox(
                                              value: isAllSelected,
                                              onChanged: _controller.toggleSelectAll,
                                            ),
                                          ),
                                          const SizedBox(width: 20),
                                          const Expanded(
                                            flex: 6,
                                            child: Text(
                                              'Đề thi',
                                              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E2238), fontSize: 15),
                                            ),
                                          ),
                                          const Expanded(
                                            flex: 2,
                                            child: Center(
                                              child: Text(
                                                'Số câu',
                                                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E2238), fontSize: 15),
                                              ),
                                            ),
                                          ),
                                          const Expanded(
                                            flex: 2,
                                            child: Center(
                                              child: Text(
                                                'Thời gian',
                                                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E2238), fontSize: 15),
                                              ),
                                            ),
                                          ),
                                          const Expanded(
                                            flex: 2,
                                            child: Center(
                                              child: Text(
                                                'Ngày tạo',
                                                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E2238), fontSize: 15),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Các dòng dữ liệu
                                    Expanded(
                                      child: ListView.separated(
                                        itemCount: exams.length,
                                        separatorBuilder: (context, index) => const Divider(color: Color(0xFFE2E8F0), height: 1),
                                        itemBuilder: (context, index) {
                                          final exam = exams[index];
                                          final isSelected = _controller.selectedExamIds.contains(exam.id);

                                          return Material(
                                            color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
                                            child: InkWell(
                                              hoverColor: const Color(0xFFF8FAFC),
                                              onTap: () => _controller.toggleItem(exam.id),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                                child: Row(
                                                  children: [
                                                    SizedBox(
                                                      width: 40,
                                                      child: Checkbox(
                                                        value: isSelected,
                                                        onChanged: (_) => _controller.toggleItem(exam.id),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 20),

                                                    // Cột Đề thi: Tên đề thi (đậm) + Tên môn học (xám nhạt dòng dưới)
                                                    Expanded(
                                                      flex: 6,
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Text(
                                                            exam.title,
                                                            style: const TextStyle(
                                                              color: Color(0xFF1E2238),
                                                              fontWeight: FontWeight.bold,
                                                              fontSize: 15,
                                                            ),
                                                          ),
                                                          const SizedBox(height: 4),
                                                          Text(
                                                            exam.subjectName,
                                                            style: const TextStyle(
                                                              color: Color(0xFF64748B),
                                                              fontSize: 13.5,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),

                                                    // Cột Số câu
                                                    Expanded(
                                                      flex: 2,
                                                      child: Center(
                                                        child: Text(
                                                          '${exam.totalQuestions}',
                                                          style: const TextStyle(
                                                            color: Color(0xFF1E2238),
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 15,
                                                          ),
                                                        ),
                                                      ),
                                                    ),

                                                    // Cột Thời gian (ví dụ: 20m)
                                                    Expanded(
                                                      flex: 2,
                                                      child: Center(
                                                        child: Text(
                                                          '${exam.timeLimit}m',
                                                          style: const TextStyle(
                                                            color: Color(0xFF1E2238),
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 15,
                                                          ),
                                                        ),
                                                      ),
                                                    ),

                                                    // Cột Ngày tạo (ví dụ: 8/11/2026)
                                                    Expanded(
                                                      flex: 2,
                                                      child: Center(
                                                        child: Text(
                                                          exam.createdAt,
                                                          style: const TextStyle(
                                                            color: Color(0xFF1E2238),
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 15,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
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
