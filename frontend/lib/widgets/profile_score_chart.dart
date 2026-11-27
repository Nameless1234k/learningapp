import 'package:flutter/material.dart';
import '../models/user_profile_model.dart';

/// Component Biểu đồ cột 5 môn học & Khối thống kê điểm số (Screen 22)
class ProfileScoreChart extends StatelessWidget {
  final bool isLoading;
  final UserStatisticsModel? stats;

  const ProfileScoreChart({
    super.key,
    required this.isLoading,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final primaryTextColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B);
    final secondaryTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    if (isLoading) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: cardBgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cardBorderColor, width: 1.5),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: Color(0xFF15193B)),
      );
    }

    final hasData = stats?.hasData == true && (stats?.totalQuestions ?? 0) > 0;

    if (!hasData) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        decoration: BoxDecoration(
          color: cardBgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cardBorderColor, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF334155).withValues(alpha: 0.5) : const Color(0xFFF8FAFC),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.analytics_outlined,
                size: 38,
                color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Chưa có thống kê',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: primaryTextColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Bạn chưa hoàn thành câu hỏi trắc nghiệm nào. Hãy làm bài luyện tập để theo dõi điểm số tại đây nhé!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: secondaryTextColor,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cardBorderColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('điểm', style: TextStyle(fontSize: 12, color: secondaryTextColor)),
              Text('môn', style: TextStyle(fontSize: 12, color: secondaryTextColor)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildBarColumn('Triết học', 56, const Color(0xFFFF6B81), isDark),
                _buildBarColumn('CNXH', 52, const Color(0xFFC084FC), isDark),
                _buildBarColumn('TT HCM', 62, const Color(0xFF4F46E5), isDark),
                _buildBarColumn('LSĐ', 59, const Color(0xFF38BDF8), isDark),
                _buildBarColumn('KTCT', 66, const Color(0xFF34D399), isDark),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Dựa trên ${stats?.totalQuestions ?? 0} câu trắc nghiệm đã làm',
              style: TextStyle(
                fontSize: 13,
                color: secondaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarColumn(String label, int score, Color barColor, bool isDark) {
    final barHeight = (score / 100) * 130;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '$score',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 38,
          height: barHeight,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 52,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
