import 'package:flutter/material.dart';

import '../../../data/db/enums.dart';
import '../../../domain/search/search_aggregator.dart';
import 'evaluation_count.dart';

/// 태그별 건수 칩. 예: `서브 7 · 👍2 👎5`. 0인 평가는 생략한다.
///
/// 메모 탭 요약 카드와 태그 통계 탭이 쓴다. 통계 탭의 칩은 켜짐 상태가 없다.
class TagSummaryChip extends StatelessWidget {
  const TagSummaryChip({
    super.key,
    required this.item,
    this.selected = false,
    required this.onTap,
  });

  final TagSummaryItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final counts = item.evaluations;

    return FilterChip(
      selected: selected,
      onSelected: (_) => onTap(),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Text('${item.name} ${item.count} ·'),
          for (final value in MemoEvaluation.values)
            if (counts.countOf(value) > 0)
              EvaluationCount(value: value, count: counts.countOf(value)),
        ],
      ),
    );
  }
}
