import 'package:flutter/material.dart';
import '../controllers/practice_controller.dart';

/// Component hàng nút chip lọc trạng thái (Tất cả / Đã làm / Chưa làm)
class PracticeFilterChips extends StatelessWidget {
  final PracticeFilter currentFilter;
  final ValueChanged<PracticeFilter> onFilterChanged;

  const PracticeFilterChips({
    super.key,
    required this.currentFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        _buildChip('Tất cả', PracticeFilter.all, isDark),
        const SizedBox(width: 8),
        _buildChip('Đã làm', PracticeFilter.completed, isDark),
        const SizedBox(width: 8),
        _buildChip('Chưa làm', PracticeFilter.uncompleted, isDark),
      ],
    );
  }

  Widget _buildChip(String label, PracticeFilter filter, bool isDark) {
    final isSelected = currentFilter == filter;

    return InkWell(
      onTap: () => onFilterChanged(filter),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B))
              : (isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isSelected
                ? (isDark ? const Color(0xFF0F172A) : Colors.white)
                : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
          ),
        ),
      ),
    );
  }
}
