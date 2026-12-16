// =========================================================================================
// [TÊN FILE]: lesson_title_helper.dart
// [VỊ TRÍ]: lib/utils/lesson_title_helper.dart
// [MỤC ĐÍCH]: Một chuẩn duy nhất cho tiêu đề bài học trên toàn ứng dụng (Admin, Giảng viên & Học viên).
// - Trích xuất tên thuần không chứa tiền tố "Bài X: ..." khi chỉnh sửa.
// - Định dạng thống nhất "Bài <lessonNo>: <tên thuần>" (hoặc "Bài <lessonNo>"), tránh lặp "Bài 1. Bài 1:".
// =========================================================================================

class LessonTitleHelper {
  LessonTitleHelper._();

  static final RegExp _prefixRegex = RegExp(
    r'^Bài\s*\d+\s*[:.\-]?\s*',
    caseSensitive: false,
  );

  /// Loại bỏ tiền tố `"Bài X:"` / `"Bài X."` ở đầu chuỗi (nếu có) để lấy phần tên thuần.
  static String stripPrefix(String rawTitle) {
    return rawTitle.replaceFirst(_prefixRegex, '').trim();
  }

  /// Định dạng tiêu đề bài học theo 1 chuẩn duy nhất: `"Bài X: tên thuần"`.
  static String format(int lessonNo, String rawTitle) {
    final clean = stripPrefix(rawTitle);
    return clean.isNotEmpty ? 'Bài $lessonNo: $clean' : 'Bài $lessonNo';
  }
}
