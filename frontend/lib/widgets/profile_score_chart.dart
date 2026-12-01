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
        child: CircularProgressIndicator(
          color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B),
        ),
      );
    }

    final scores = stats?.subjectScores ?? [];
    final hasData = stats?.hasData == true && scores.isNotEmpty;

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

    const palette = [
      Color(0xFFFF6B81),
      Color(0xFFC084FC),
      Color(0xFF4F46E5),
      Color(0xFF38BDF8),
      Color(0xFF34D399),
      Color(0xFFF59E0B),
    ];

    final axisColor = isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8);
    final gridColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    const double topHeadroom = 20.0;
    const double plotHeight = 140.0;
    const double bottomAxisHeight = 32.0;
    const yTicks = [100, 75, 50, 25, 0];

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
              Text(
                'Điểm TB (Trục Y)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: secondaryTextColor),
              ),
              Text(
                'Môn học (Trục X)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: secondaryTextColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: topHeadroom + plotHeight + bottomAxisHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Trục Y cố định bên trái (vạch chia 100, 75, 50, 25, 0)
                SizedBox(
                  width: 34,
                  height: topHeadroom + plotHeight + bottomAxisHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final tick in yTicks)
                        Positioned(
                          top: topHeadroom + (1.0 - tick / 100.0) * plotHeight - 7,
                          right: 0,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$tick',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: secondaryTextColor,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(width: 4, height: 1.2, color: axisColor),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Khu vực cột + lưới ngang + trục X (cuộn ngang nếu > 5 môn)
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const double axisWidth = 1.4;
                      final availableWidth = constraints.maxWidth;
                      final plotAvailableWidth = (availableWidth - axisWidth).clamp(0.0, double.infinity);
                      final colWidth = scores.length > 5
                          ? 64.0
                          : (plotAvailableWidth / scores.length).clamp(48.0, double.infinity);
                      final contentWidth = scores.length * colWidth + axisWidth;

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: contentWidth,
                          height: topHeadroom + plotHeight + bottomAxisHeight,
                          child: Column(
                            children: [
                              // Vùng đồ thị có trục Y (viền trái) & trục X (viền dưới)
                              Container(
                                height: topHeadroom + plotHeight,
                                decoration: BoxDecoration(
                                  border: Border(
                                    left: BorderSide(color: axisColor, width: axisWidth),
                                    bottom: BorderSide(color: axisColor, width: axisWidth),
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    // Các đường kẻ chia ngang tương ứng 100, 75, 50, 25
                                    for (final tick in [100, 75, 50, 25])
                                      Positioned(
                                        top: topHeadroom + (1.0 - tick / 100.0) * plotHeight,
                                        left: 0,
                                        right: 0,
                                        child: Container(height: 1, color: gridColor),
                                      ),

                                    // Các cột điểm
                                    Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 0,
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: List<Widget>.generate(scores.length, (idx) {
                                          final item = scores[idx];
                                          final color = palette[idx % palette.length];
                                          return SizedBox(
                                            width: colWidth,
                                            child: _buildBarColumn(
                                              item.score,
                                              color,
                                              isDark,
                                              plotHeight: plotHeight,
                                              tooltipName: item.subjectName,
                                            ),
                                          );
                                        }),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Nhãn các môn nằm dưới trục X (canh thẳng với từng cột)
                              Padding(
                                padding: const EdgeInsets.only(left: axisWidth),
                                child: SizedBox(
                                  height: bottomAxisHeight,
                                  child: Row(
                                    children: List<Widget>.generate(scores.length, (idx) {
                                      final item = scores[idx];
                                      final label = item.subjectCode.isNotEmpty
                                          ? item.subjectCode
                                          : item.subjectName;
                                      return SizedBox(
                                        width: colWidth,
                                        child: Padding(
                                          padding: const EdgeInsets.only(top: 7.0, left: 2.0, right: 2.0),
                                          child: Text(
                                            label,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: primaryTextColor,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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

  Widget _buildBarColumn(
    double score,
    Color barColor,
    bool isDark, {
    required double plotHeight,
    String? tooltipName,
  }) {
    final clampedScore = score.clamp(0.0, 100.0);
    final barHeight = (clampedScore / 100.0) * (plotHeight - 1.4);
    final scoreText = clampedScore == clampedScore.roundToDouble()
        ? clampedScore.toInt().toString()
        : clampedScore.toStringAsFixed(1);

    return Tooltip(
      message: '${tooltipName ?? ''}: $scoreText điểm',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            scoreText,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: 34,
            height: barHeight,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ),
        ],
      ),
    );
  }
}
