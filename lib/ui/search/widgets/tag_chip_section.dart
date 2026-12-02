import 'package:flutter/material.dart';

import '../../../data/db/enums.dart';
import '../../../domain/search/search_aggregator.dart';
import '../../core/labels.dart';
import 'tag_summary_chip.dart';

/// 태그 통계 탭의 태그 칩 영역. 같이 달린 태그와 전체 메모에 달린 태그가 함께 쓴다.
///
/// 제목과 설명 아래에 카테고리마다 한 줄씩, 왼쪽에 카테고리 이름과 오른쪽에 칩을
/// 두고 줄 사이를 구분선으로 나눈다.
class TagChipSection extends StatelessWidget {
  const TagChipSection({
    super.key,
    required this.title,
    required this.description,
    required this.groups,
    required this.emptyMessage,
    required this.onTapItem,
    this.trailing,
  });

  /// 카테고리 이름 칸의 너비. `컨디션`이 한 줄에 들어간다.
  static const _categoryWidth = 64.0;

  final String title;
  final String description;

  /// 칩이 있는 카테고리만, 보여줄 순서대로 담는다.
  final Map<TagCategory, List<TagSummaryItem>> groups;

  /// [groups]가 비었을 때의 문구.
  final String emptyMessage;
  final ValueChanged<TagSummaryItem> onTapItem;

  /// 설명 아래 줄 오른쪽 끝에 두는 위젯(정렬 메뉴).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final divider = Divider(height: 1, color: theme.colorScheme.outlineVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
        if (trailing case final trailing?)
          Align(alignment: Alignment.centerRight, child: trailing)
        else
          const SizedBox(height: 12),
        if (groups.isEmpty) ...[
          divider,
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              emptyMessage,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          ),
        ] else
          for (final MapEntry(key: category, value: items)
              in groups.entries) ...[
            divider,
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: _categoryWidth,
                    // 칩 첫 줄의 글자와 높이를 맞춘다.
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(
                        category.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final item in items)
                          TagSummaryChip(
                            item: item,
                            onTap: () => onTapItem(item),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        if (groups.isNotEmpty) divider,
      ],
    );
  }
}
