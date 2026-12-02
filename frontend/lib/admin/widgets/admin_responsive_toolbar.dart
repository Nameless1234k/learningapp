import 'dart:math' as math;
import 'package:flutter/material.dart';

// =========================================================================================
// [TÊN FILE: admin_responsive_toolbar.dart]
// [VỊ TRÍ]: lib/admin/widgets/admin_responsive_toolbar.dart
// [MỤC ĐÍCH]: Bộ Widget dùng chung theo mô hình Ponytail MVC cho trang Quản trị Web:
// - AdminPageHeader: Tiêu đề + phụ đề + bộ đếm bên phải, tự xuống dòng không tràn chữ.
// - AdminResponsiveToolbar: Giữ nguyên vị trí 1 hàng trên màn hình rộng, tự co giãn ô tìm kiếm
//   và tự xuống hàng gọn gàng khi thu nhỏ hoặc phóng to trình duyệt (chống RenderFlex overflow).
// - AdminFilterDropdown: Dropdown dạng pill vừa khít nội dung, chống tràn chữ/chevron.
// - AdminHorizontalScrollTable: Bọc bảng dữ liệu để tự fit trên màn rộng và cuộn ngang khi quá hẹp.
// =========================================================================================

class AdminPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String countLabel;

  const AdminPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.countLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E2238),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 15, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            countLabel,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class AdminResponsiveToolbar extends StatelessWidget {
  final List<Widget> actions;
  final Widget searchBar;
  final Widget? filter;
  final double searchMaxWidth;
  final double wideBreakpoint;

  const AdminResponsiveToolbar({
    super.key,
    required this.actions,
    required this.searchBar,
    this.filter,
    this.searchMaxWidth = 320,
    this.wideBreakpoint = 880,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        if (maxW >= wideBreakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: actions,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: 160,
                            maxWidth: searchMaxWidth,
                          ),
                          child: searchBar,
                        ),
                      ),
                      if (filter != null) ...[
                        const SizedBox(width: 16),
                        filter!,
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        final compactSearchW = math.min(searchMaxWidth, maxW);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: actions,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: math.min(200.0, maxW),
                    maxWidth: compactSearchW,
                  ),
                  child: searchBar,
                ),
                ?filter,
              ],
            ),
          ],
        );
      },
    );
  }
}

class AdminFilterDropdown<T> extends StatelessWidget {
  final T? value;
  final String? hintText;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final double maxLabelWidth;

  const AdminFilterDropdown({
    super.key,
    required this.value,
    this.hintText,
    required this.items,
    required this.onChanged,
    this.maxLabelWidth = 190,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boundedMax = constraints.hasBoundedWidth
            ? math.max(96.0, math.min(maxLabelWidth, constraints.maxWidth - 62))
            : maxLabelWidth;

        return Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF94A3B8), width: 1.5),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              hint: hintText != null
                  ? ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: boundedMax),
                      child: Text(
                        hintText!,
                        style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    )
                  : null,
              icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF475569)),
              selectedItemBuilder: (context) => items.map((item) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: boundedMax),
                    child: DefaultTextStyle.merge(
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      child: item.child,
                    ),
                  ),
                );
              }).toList(),
              items: items,
              onChanged: onChanged,
            ),
          ),
        );
      },
    );
  }
}

class AdminHorizontalScrollTable extends StatelessWidget {
  final double minWidth;
  final Widget child;

  const AdminHorizontalScrollTable({
    super.key,
    this.minWidth = 680,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= minWidth) {
          return child;
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: minWidth,
            height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
            child: child,
          ),
        );
      },
    );
  }
}
