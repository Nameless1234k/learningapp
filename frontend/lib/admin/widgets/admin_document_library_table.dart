import 'package:flutter/material.dart';
import '../models/admin_document_model.dart';
import '../models/admin_lesson_model.dart';

class AdminDocumentLibraryTable extends StatelessWidget {
  final List<AdminDocumentModel> documents;
  final List<AdminLessonModel> lessons;
  final Set<String> selectedItemIds;
  final ValueChanged<String> onToggleItem;
  final ValueChanged<bool?> onToggleSelectAll;

  const AdminDocumentLibraryTable({
    super.key,
    required this.documents,
    this.lessons = const [],
    required this.selectedItemIds,
    required this.onToggleItem,
    required this.onToggleSelectAll,
  });

  @override
  Widget build(BuildContext context) {
    if (documents.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có tài liệu PDF nào.',
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16),
        ),
      );
    }

    final isAllSelected = selectedItemIds.length == documents.length && documents.isNotEmpty;

    return Column(
      children: [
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
                  onChanged: onToggleSelectAll,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(flex: 4, child: Text('Tên tài liệu PDF', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 14))),
              const SizedBox(width: 12),
              const Expanded(flex: 3, child: Text('Môn học', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 14))),
              const SizedBox(width: 12),
              const Expanded(flex: 2, child: Text('Số trang / Dung lượng', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 14))),
              const SizedBox(width: 12),
              const Expanded(flex: 3, child: Text('Bài học gắn', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 14))),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: documents.length,
            separatorBuilder: (_, _) => const Divider(color: Color(0xFFE2E8F0), height: 1),
            itemBuilder: (context, index) {
              final doc = documents[index];
              final isSelected = selectedItemIds.contains(doc.id);
              final pagesText = doc.totalPages != null ? '${doc.totalPages} trang' : '—';
              final sizeText = doc.fileSizeMb != null ? '${doc.fileSizeMb!.toStringAsFixed(1)} MB' : '';

              return Material(
                color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
                child: InkWell(
                  hoverColor: const Color(0xFFF1F5F9),
                  onTap: () => onToggleItem(doc.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 40,
                          child: Checkbox(
                            value: isSelected,
                            onChanged: (_) => onToggleItem(doc.id),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 4,
                          child: Row(
                            children: [
                              const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFDC2626), size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  doc.fileName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF1E2238)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: Text(
                            doc.subjectName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Text(
                            sizeText.isNotEmpty ? '$pagesText · $sizeText' : pagesText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: Builder(
                            builder: (context) {
                              final linkedLessons = lessons
                                  .where((l) => l.documentId == doc.id)
                                  .toList()
                                ..sort((a, b) => a.lessonNo.compareTo(b.lessonNo));
                              final count = linkedLessons.isNotEmpty
                                  ? linkedLessons.length
                                  : doc.linkedLessonsCount;
                              final tooltipMsg = linkedLessons.isNotEmpty
                                  ? linkedLessons.map((l) => l.title).join(', ')
                                  : (count > 0 ? '$count bài học đã gắn' : 'Chưa gắn bài học nào');

                              return Tooltip(
                                message: tooltipMsg,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: count > 0
                                            ? const Color(0xFFDBEAFE)
                                            : const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        count > 0 ? '$count bài học' : 'Chưa gắn bài',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: count > 0
                                              ? const Color(0xFF1D4ED8)
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                    if (linkedLessons.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          linkedLessons.map((l) => 'Bài ${l.lessonNo}').join(', '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF475569),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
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
    );
  }
}
