import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/search/search_aggregator.dart';
import '../search_notifier.dart';
import '../search_providers.dart';
import '../search_state.dart';
import '../sheets/session_detail_sheet.dart';
import 'empty_result.dart';
import 'evaluation_toggle_row.dart';
import 'memo_result_card.dart';
import 'tag_summary_card.dart';

/// 조회 화면의 메모 탭. 평가 토글, 정렬, 요약 카드는 고정이고 메모 카드만 스크롤된다.
class MemoResultTab extends ConsumerStatefulWidget {
  const MemoResultTab({super.key});

  @override
  ConsumerState<MemoResultTab> createState() => _MemoResultTabState();
}

class _MemoResultTabState extends ConsumerState<MemoResultTab>
    with AutomaticKeepAliveClientMixin {
  /// 태그 통계 탭에 다녀와도 스크롤 위치가 남게 한다.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final memos = ref.watch(searchResultsProvider).value;
    final hierarchy = ref.watch(searchTagHierarchyProvider).value;
    final state = ref.watch(searchProvider);
    final SearchState(
      :filter,
      memoSort: sort,
      :summaryExpanded,
      :summaryTagIds,
    ) = state;
    final notifier = ref.read(searchProvider.notifier);

    if (memos == null || hierarchy == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (memos.isEmpty) {
      return Column(
        children: [
          const EvaluationToggleRow(),
          Expanded(
            child: EmptyResult(
              message: '조건에 맞는 메모가 없어요.',
              onClearEvaluations: filter.evaluations.isEmpty
                  ? null
                  : notifier.clearEvaluations,
              onResetFilter: filter.hasSessionConditions
                  ? notifier.resetSessionConditions
                  : null,
            ),
          ),
        ],
      );
    }

    final sorted = SearchAggregator.sortMemos(
      SearchAggregator.narrowByTags(memos, summaryTagIds),
      sort,
    );
    final summary = SearchAggregator.summarize(memos, hierarchy);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EvaluationToggleRow(
          trailing: TextButton.icon(
            onPressed: notifier.toggleMemoSort,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.only(left: 8),
            ),
            icon: const Icon(Icons.swap_vert, size: 18),
            label: Text(sort == MemoSort.newest ? '최신순' : '오래된순'),
          ),
        ),
        if (summary.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TagSummaryCard(
              items: summary,
              selectedTagIds: summaryTagIds,
              expanded: summaryExpanded,
              onToggle: notifier.toggleSummary,
              onTapItem: notifier.toggleSummaryTag,
            ),
          ),
        Expanded(
          child: ListView.separated(
            // 조건, 좁혀 보기, 정렬이 바뀌면 목록을 새로 만들어 맨 위에서 시작한다.
            // 요약 카드를 접고 펴는 것은 목록과 상관없어서 뺀다.
            key: ValueKey(state.copyWith(summaryExpanded: false)),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: sorted.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final memo = sorted[index];
              return MemoResultCard(
                memo: memo,
                hierarchy: hierarchy,
                onTap: () => showSessionDetailSheet(
                  context,
                  sessionId: memo.session.id,
                  focus: (label: '선택한 메모', memoIds: {memo.id}),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
