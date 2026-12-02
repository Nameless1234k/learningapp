import 'package:flutter/material.dart';

// =========================================================================================
// [TÊN FILE: app_bottom_nav_bar.dart]
// [VỊ TRÍ]: lib/widgets/app_bottom_nav_bar.dart
// [TẦNG KIẾN TRÚC]: View Component (Pattern MVC)
// [MỤC ĐÍCH]: Component tái sử dụng hiển thị thanh điều hướng đáy (Bottom Navigation Bar):
// - Thiết kế chuẩn theo Adobe XD Screen 1, 9, 22.
// - 5 Tabs: Trang chủ, Tra cứu, Tài liệu, Luyện tập, Cá nhân.
// - Tự động thích ứng màu sắc hoàn hảo cho cả Light Mode và Dark Mode.
// =========================================================================================

class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final PageController? pageController;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    this.pageController,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBgColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final navBorderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);
    final activeColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B);

    return Container(
      decoration: BoxDecoration(
        color: navBgColor,
        border: Border(
          top: BorderSide(
            color: navBorderColor,
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final totalWidth = constraints.maxWidth;
            final tabWidth = totalWidth / 5;
            const indicatorWidth = 40.0;

            Widget buildIndicator() {
              if (totalWidth <= 0.0 || totalWidth.isNaN || totalWidth.isInfinite) {
                return const SizedBox.shrink();
              }

              final double maxLeft = (totalWidth - indicatorWidth) > 0.0
                  ? (totalWidth - indicatorWidth)
                  : 0.0;

              if (pageController != null) {
                return AnimatedBuilder(
                  animation: pageController!,
                  builder: (context, _) {
                    final double page = (pageController!.hasClients && pageController!.page != null)
                        ? pageController!.page!
                        : currentIndex.toDouble();
                    final double rawLeft = (page + 0.5) * tabWidth - (indicatorWidth / 2);
                    final double indicatorLeft = rawLeft.isFinite ? rawLeft : 0.0;

                    return Positioned(
                      top: 0,
                      left: indicatorLeft.clamp(0.0, maxLeft),
                      child: Container(
                        width: indicatorWidth,
                        height: 3.0,
                        decoration: BoxDecoration(
                          color: activeColor,
                          borderRadius: BorderRadius.circular(1.5),
                        ),
                      ),
                    );
                  },
                );
              }

              final double rawLeft = (currentIndex + 0.5) * tabWidth - (indicatorWidth / 2);
              final double indicatorLeft = rawLeft.isFinite ? rawLeft : 0.0;
              return Positioned(
                top: 0,
                left: indicatorLeft.clamp(0.0, maxLeft),
                child: Container(
                  width: indicatorWidth,
                  height: 3.0,
                  decoration: BoxDecoration(
                    color: activeColor,
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
              );
            }

            Widget buildNavItems() {
              if (pageController != null) {
                return AnimatedBuilder(
                  animation: pageController!,
                  builder: (context, _) {
                    final double page = (pageController!.hasClients && pageController!.page != null)
                        ? pageController!.page!
                        : currentIndex.toDouble();

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildNavItem(
                              index: 0,
                              icon: Icons.home_outlined,
                              activeIcon: Icons.home_rounded,
                              label: 'Trang chủ',
                              isDark: isDark,
                              page: page,
                            ),
                          ),
                          Expanded(
                            child: _buildNavItem(
                              index: 1,
                              icon: Icons.search_rounded,
                              activeIcon: Icons.search_rounded,
                              label: 'Tra cứu',
                              isDark: isDark,
                              page: page,
                            ),
                          ),
                          Expanded(
                            child: _buildNavItem(
                              index: 2,
                              icon: Icons.menu_book_outlined,
                              activeIcon: Icons.menu_book_rounded,
                              label: 'Tài liệu',
                              isDark: isDark,
                              page: page,
                            ),
                          ),
                          Expanded(
                            child: _buildNavItem(
                              index: 3,
                              icon: Icons.checklist_outlined,
                              activeIcon: Icons.checklist_rounded,
                              label: 'Luyện tập',
                              isDark: isDark,
                              page: page,
                            ),
                          ),
                          Expanded(
                            child: _buildNavItem(
                              index: 4,
                              icon: Icons.person_outline_rounded,
                              activeIcon: Icons.person_rounded,
                              label: 'Cá nhân',
                              isDark: isDark,
                              page: page,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              }

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildNavItem(
                        index: 0,
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                        label: 'Trang chủ',
                        isDark: isDark,
                        page: currentIndex.toDouble(),
                      ),
                    ),
                    Expanded(
                      child: _buildNavItem(
                        index: 1,
                        icon: Icons.search_rounded,
                        activeIcon: Icons.search_rounded,
                        label: 'Tra cứu',
                        isDark: isDark,
                        page: currentIndex.toDouble(),
                      ),
                    ),
                    Expanded(
                      child: _buildNavItem(
                        index: 2,
                        icon: Icons.menu_book_outlined,
                        activeIcon: Icons.menu_book_rounded,
                        label: 'Tài liệu',
                        isDark: isDark,
                        page: currentIndex.toDouble(),
                      ),
                    ),
                    Expanded(
                      child: _buildNavItem(
                        index: 3,
                        icon: Icons.checklist_outlined,
                        activeIcon: Icons.checklist_rounded,
                        label: 'Luyện tập',
                        isDark: isDark,
                        page: currentIndex.toDouble(),
                      ),
                    ),
                    Expanded(
                      child: _buildNavItem(
                        index: 4,
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Cá nhân',
                        isDark: isDark,
                        page: currentIndex.toDouble(),
                      ),
                    ),
                  ],
                ),
              );
            }

            return Stack(
              children: [
                buildNavItems(),
                buildIndicator(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isDark,
    required double page,
  }) {
    final bool isSelected = page.round() == index;
    final Color activeColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF15193B);
    final Color inactiveColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF8E8E93);
    final double dist = (page - index).abs().clamp(0.0, 1.0);
    final Color itemColor = Color.lerp(activeColor, inactiveColor, dist) ?? (isSelected ? activeColor : inactiveColor);

    return InkWell(
      onTap: () => onTabSelected(index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: itemColor,
              size: 26,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: itemColor,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
