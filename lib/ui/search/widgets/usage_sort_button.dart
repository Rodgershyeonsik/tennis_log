import 'package:flutter/material.dart';

import '../../../domain/search/search_stats.dart';

extension on TagUsageSort {
  String get label => switch (this) {
    TagUsageSort.count => '많이 쓴 순',
    TagUsageSort.good => '잘함 순',
    TagUsageSort.bad => '못함 순',
  };
}

/// 전체 메모에 달린 태그의 정렬 메뉴 버튼.
class UsageSortButton extends StatefulWidget {
  const UsageSortButton({
    super.key,
    required this.options,
    required this.sort,
    required this.onChanged,
  });

  /// 메뉴에 보여줄 정렬.
  final List<TagUsageSort> options;
  final TagUsageSort sort;
  final ValueChanged<TagUsageSort> onChanged;

  @override
  State<UsageSortButton> createState() => _UsageSortButtonState();
}

class _UsageSortButtonState extends State<UsageSortButton> {
  static const _menuWidth = 160.0;

  bool _open = false;

  void _setOpen(bool open) => setState(() => _open = open);

  /// 고른 항목은 배경색과 굵은 글씨로만 표시한다(차트 태그 메뉴와 같다).
  PopupMenuItem<TagUsageSort> _item(BuildContext context, TagUsageSort sort) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = sort == widget.sort;

    return PopupMenuItem(
      value: sort,
      padding: EdgeInsets.zero,
      child: Container(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: selected ? scheme.primaryContainer : null,
        child: Text(
          sort.label,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
            fontWeight: selected ? FontWeight.w700 : null,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // 버튼이 오른쪽 끝에 있어서 메뉴는 버튼 오른쪽 끝에 맞춰 열린다.
    return PopupMenuButton<TagUsageSort>(
      tooltip: '정렬',
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(
        minWidth: _menuWidth,
        maxWidth: _menuWidth,
      ),
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      itemBuilder: (context) => [
        for (final sort in widget.options) _item(context, sort),
      ],
      onOpened: () => _setOpen(true),
      onCanceled: () => _setOpen(false),
      onSelected: (sort) {
        _setOpen(false);
        widget.onChanged(sort);
      },
      child: SizedBox(
        height: kMinInteractiveDimension,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(Icons.sort, size: 20, color: scheme.primary),
              Text(
                widget.sort.label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                ),
              ),
              Icon(
                _open ? Icons.expand_less : Icons.expand_more,
                size: 20,
                color: scheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
