import 'package:flutter/material.dart';
import '../models/practice_model.dart';

/// Component hiển thị banner nổi bật "ĐỀ MỚI NHẤT" (Screen 11)
class PracticeFeaturedBanner extends StatelessWidget {
  final PracticeExamModel exam;
  final VoidCallback onStart;

  const PracticeFeaturedBanner({
    super.key,
    required this.exam,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Màu sắc thích ứng theo chế độ sáng/tối (Dark Mode hài hoà, tương phản cao, dễ nhìn)
    final cardBgColor = isDark ? const Color(0xFF1E293B) : const Color(0xFF15193B);
    final borderColor = isDark ? const Color(0xFF334155) : null;
    final badgeColor = isDark ? const Color(0xFF38BDF8) : Colors.white.withValues(alpha: 0.9);
    final badgeBgColor = isDark
        ? const Color(0xFF38BDF8).withValues(alpha: 0.15)
        : Colors.white.withValues(alpha: 0.15);
    final titleColor = isDark ? const Color(0xFFF8FAFC) : Colors.white;
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : Colors.white.withValues(alpha: 0.7);
    final btnBgColor = isDark ? const Color(0xFF38BDF8) : Colors.white;
    final btnTextColor = isDark ? const Color(0xFF0F172A) : const Color(0xFF15193B);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22.0),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(22),
        border: borderColor != null ? Border.all(color: borderColor, width: 1.2) : null,
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : const Color(0xFF15193B).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Huy hiệu "ĐỀ MỚI NHẤT"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBgColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.adjust_rounded,
                  size: 15,
                  color: badgeColor,
                ),
                const SizedBox(width: 6),
                Text(
                  'ĐỀ MỚI NHẤT',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            exam.title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${exam.totalQuestions} câu - ${exam.timeLimit} phút • ${exam.subjectName}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: subtitleColor,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: onStart,
            style: ElevatedButton.styleFrom(
              backgroundColor: btnBgColor,
              foregroundColor: btnTextColor,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Bắt đầu làm',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: btnTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
