import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

// =========================================================================================
// [TÊN FILE]: pdf_dropzone_field.dart
// [VỊ TRÍ]: lib/admin/widgets/pdf_dropzone_field.dart
// [TẦNG KIẾN TRÚC]: Shared Widget (Presentation Layer - Ponytail DRY)
// [MỤC ĐÍCH]:
// - Tái sử dụng khối giao diện kéo thả / chọn tệp PDF và thẻ xem trước tệp đã chọn
//   dùng chung cho LessonDialog (Bài học) và DocumentDialog (Tài liệu PDF).
// - Tập trung logic chọn file .pdf qua FilePicker và kiểm tra giới hạn 200 MB.
// =========================================================================================

class PdfDropzoneField extends StatelessWidget {
  static const int maxFileSize = 200 * 1024 * 1024; // 200 MB

  final String label;
  final String? fileName;
  final int? fileSizeBytes;
  final double? existingFileSizeMb;
  final String defaultSubtitle;
  final bool enabled;
  final void Function({
    required String fileName,
    required List<int> fileBytes,
    required int fileSizeBytes,
  }) onFilePicked;
  final VoidCallback? onRemoveFile;
  final ValueChanged<String>? onError;

  const PdfDropzoneField({
    super.key,
    this.label = 'Tài liệu',
    this.fileName,
    this.fileSizeBytes,
    this.existingFileSizeMb,
    this.defaultSubtitle = 'Tệp PDF',
    this.enabled = true,
    required this.onFilePicked,
    this.onRemoveFile,
    this.onError,
  });

  bool get _hasSelectedFile =>
      fileName != null && fileName!.trim().isNotEmpty && fileName != 'Chưa có file';

  String _formatSizeSubtitle() {
    if (fileSizeBytes != null) {
      return fileSizeBytes! >= 1024 * 1024
          ? '${(fileSizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB'
          : '${(fileSizeBytes! / 1024).round()} KB';
    }
    if (existingFileSizeMb != null) {
      return '${existingFileSizeMb!.toStringAsFixed(1)} MB';
    }
    return defaultSubtitle;
  }

  Future<void> _pickPdfFile() async {
    if (!enabled) return;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (files.isEmpty) return;

      final file = files.first;
      final size = (await file.length()) ?? 0;
      if (size > maxFileSize) {
        onError?.call('Chỉ chấp nhận file PDF tối đa 200 MB');
        return;
      }

      final bytes = await file.readAsBytes();
      onFilePicked(
        fileName: file.name,
        fileBytes: bytes,
        fileSizeBytes: size,
      );
    } catch (e) {
      onError?.call('Không thể chọn file: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E2238),
          ),
        ),
        const SizedBox(height: 8),
        if (_hasSelectedFile)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.description,
                    color: Color(0xFFD97706),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2238),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _formatSizeSubtitle(),
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: enabled ? _pickPdfFile : null,
                  icon: const Icon(Icons.sync, size: 16, color: Color(0xFF2563EB)),
                  label: const Text(
                    'Đổi file',
                    style: TextStyle(fontSize: 13, color: Color(0xFF2563EB)),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
                if (onRemoveFile != null) ...[
                  const SizedBox(width: 4),
                  Tooltip(
                    message: 'Gỡ file PDF này',
                    child: InkWell(
                      onTap: enabled ? onRemoveFile : null,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 18,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          InkWell(
            onTap: enabled ? _pickPdfFile : null,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.upload_file_outlined,
                      size: 32,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Kéo và thả file vào đây để đưa lên',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF1E2238),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Hoặc chọn đường dẫn cho file .pdf (tối đa 200 MB)',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF2563EB),
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
