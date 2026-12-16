import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../search_notifier.dart';
import '../search_providers.dart';
import '../sheets/tag_memo_sheet.dart';
import '../stats_notifier.dart';
import 'empty_result.dart';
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
        onReset: ref.read(searchProvider.notifier).resetSessionConditions,
      );
    }

    final first = Formatters.dateWithWeekday(firstDate);
    final last = Formatters.dateWithWeekday(lastDate);

    String tagName(int tagId) => '#${hierarchy.tagOf(tagId)?.name ?? ''}';

    // 칩의 메모 시트. 제목은 차트 태그가 있으면 `#포핸드  #짧은공`, 없으면 `#짧은공`.
    void openSheet(int tagId) {
      final memos = aggregates.memosWithTag(tagId);
      final sheetFirst = Formatters.shortDate(firstDate);
      final sheetLast = Formatters.shortDate(lastDate);
      final period = sheetFirst == sheetLast
          ? sheetLast
          : '$sheetFirst – $sheetLast';

      showTagMemoSheet(
        context,
        title: [?selection.chartTagId, tagId].map(tagName).join('  '),
        subtitle: '메모 ${memos.length} · $period',
        memos: memos,
        hierarchy: hierarchy,
      );
    }

    // 차트 태그를 골랐으면 같이 달린 태그, 태그 전체이면 전체 메모에 달린 태그.
    final chartTagId = selection.chartTagId;
    final tagChips = chartTagId != null
        ? TagChipSection(
            title:
                '${tagName(chartTagId)} 메모 ${aggregates.chartMemos.length}건에 '
                '같이 달린 태그',
            description: '칩을 누르면 두 태그가 함께 달린 메모를 시트로 보여줘요',
            groups: aggregates.relatedTags(),
            emptyMessage: '같이 달린 태그가 없어요.',
            onTapItem: (item) => openSheet(item.tagId),
          )
        : TagChipSection(
            title: '전체 메모 ${aggregates.totalMemoCount}건에 달린 태그',
            description: '기술·폼·상황 태그만 보여줘요. 칩을 누르면 그 태그가 달린 메모를 시트로 보여줘요',
            groups: aggregates.usedTags(selection.usageSort),
            emptyMessage: '달린 태그가 없어요.',
            onTapItem: (item) => openSheet(item.tagId),
            trailing: UsageSortButton(
              sort: selection.usageSort,
              onChanged: selectionNotifier.setUsageSort,
            ),
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 필터 재구성 전까지의 임시 안내.
          if (filter != filter.sessionOnly) ...[
            Text(
              '평가·태그 필터는 통계에 적용되지 않아요',
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            spacing: 8,
            children: [
              Icon(Icons.calendar_today_outlined, size: 18, color: muted),
              Flexible(
                child: Text(
                  aggregates.sessions.length == 1 ? last : '$first – $last',
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SessionTrendCard(
            aggregates: aggregates,
            hierarchy: hierarchy,
            chartTagId: selection.chartTagId,
            selectedSessionId: selection.selectedSessionId,
            onChartTagChanged: selectionNotifier.setChartTag,
            onSelectSession: selectionNotifier.selectSession,
          ),
          const SizedBox(height: 24),
          tagChips,
        ],
      ),
    );
  }
}
