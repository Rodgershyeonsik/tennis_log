import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/search/search_stats.dart';
import '../../core/formatters.dart';
import '../search_filter_labels.dart';
import '../search_notifier.dart';
import '../search_providers.dart';
import '../sheets/tag_memo_sheet.dart';
import '../stats_notifier.dart';
import 'empty_result.dart';
import 'evaluation_toggle_row.dart';
import 'session_trend_card.dart';
import 'tag_chip_section.dart';
import 'usage_sort_button.dart';

/// 조회 화면의 태그 통계 탭.
class StatsTab extends ConsumerStatefulWidget {
  const StatsTab({super.key});

  @override
  ConsumerState<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends ConsumerState<StatsTab>
    with AutomaticKeepAliveClientMixin {
  /// 메모 탭에 다녀와도 스크롤 위치가 남게 한다.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final aggregates = ref.watch(searchStatsProvider);
    final hierarchy = ref.watch(searchTagHierarchyProvider).value;
    final selection = ref.watch(statsProvider);
    final selectionNotifier = ref.read(statsProvider.notifier);
    final filter = ref.watch(searchProvider.select((state) => state.filter));

    if (aggregates == null || hierarchy == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final firstDate = aggregates.firstDate;
    final lastDate = aggregates.lastDate;
    if (firstDate == null || lastDate == null) {
      return EmptyResult(
        message: '조건에 맞는 세션이 없어요.',
        onResetFilter: filter.hasSessionConditions
            ? ref.read(searchProvider.notifier).resetSessionConditions
            : null,
      );
    }

    final first = Formatters.shortDate(firstDate);
    final last = Formatters.shortDate(lastDate);
    final period = first == last ? last : '$first – $last';

    String tagName(int tagId) => '#${hierarchy.tagOf(tagId)?.name ?? ''}';

    // 칩의 메모 시트. 제목은 차트 태그가 있으면 `#포핸드  #짧은공`, 없으면 `#짧은공`.
    void openSheet(int tagId) {
      final memos = aggregates.memosWithTag(tagId);

      showTagMemoSheet(
        context,
        title: [?selection.chartTagId, tagId].map(tagName).join('  '),
        subtitle: '메모 ${memos.length} · $period',
        memos: memos,
        hierarchy: hierarchy,
      );
    }

    // 차트 태그를 골랐으면 같이 달린 태그, 태그 전체이면 전체 메모에 달린 태그.
    // 평가를 켰으면 제목의 `메모` 앞에 쓴다.
    final chartTagId = selection.chartTagId;
    final evaluations = filter.evaluations;
    final memoFilterLabel = chartTagId == null && evaluations.isEmpty
        ? null
        : [
            if (chartTagId != null) tagName(chartTagId),
            if (evaluations.isNotEmpty) evaluationsTitleLabel(evaluations),
          ].join(' ');

    // 고른 정렬이 지금 평가에서 뜻이 없으면 잠시 많이 쓴 순으로 보여준다. 고른 값은
    // 남아서 평가를 끄면 돌아온다.
    final usageSorts = aggregates.usageSorts;
    final usageSort = usageSorts.contains(selection.usageSort)
        ? selection.usageSort
        : TagUsageSort.count;

    final tagChips = chartTagId != null
        ? TagChipSection(
            title:
                '$memoFilterLabel 메모 ${aggregates.chartMemos.length}건에 같이 달린 태그',
            description: '칩을 누르면 두 태그가 함께 달린 메모를 시트로 보여줘요',
            groups: aggregates.relatedTags(),
            emptyMessage: '같이 달린 태그가 없어요.',
            onTapItem: (item) => openSheet(item.tagId),
          )
        : TagChipSection(
            title:
                '${memoFilterLabel ?? '전체'} 메모 ${aggregates.totalMemoCount}건에 달린 태그',
            description: '기술·폼·상황 태그만 보여줘요. 칩을 누르면 그 태그가 달린 메모를 시트로 보여줘요',
            groups: aggregates.usedTags(usageSort),
            emptyMessage: '달린 태그가 없어요.',
            onTapItem: (item) => openSheet(item.tagId),
            trailing: usageSorts.length < 2
                ? null
                : UsageSortButton(
                    options: usageSorts,
                    sort: usageSort,
                    onChanged: selectionNotifier.setUsageSort,
                  ),
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EvaluationToggleRow(
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(Icons.calendar_today_outlined, size: 16, color: muted),
                Text(
                  period,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SessionTrendCard(
              aggregates: aggregates,
              hierarchy: hierarchy,
              chartTagId: chartTagId,
              evaluations: evaluations,
              memoFilterLabel: memoFilterLabel,
              selectedSessionId: selection.selectedSessionId,
              onChartTagChanged: selectionNotifier.setChartTag,
              onSelectSession: selectionNotifier.selectSession,
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: tagChips,
          ),
        ],
      ),
    );
  }
}
