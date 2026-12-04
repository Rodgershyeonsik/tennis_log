import 'package:flutter/material.dart';

import '../../../domain/search/search_models.dart';
import '../../../domain/search/tag_hierarchy.dart';
import '../widgets/memo_result_card.dart';

/// 태그 통계 탭에서 칩을 눌렀을 때의 메모 시트(읽기 전용).
///
/// 보여줄 메모와 문구는 칩을 누른 쪽에서 정해서 넘긴다. 카드를 눌러도 아무 동작이
/// 없다.
///
/// 내비게이션 바까지 덮도록 루트 내비게이터에 띄운다.
Future<void> showTagMemoSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required List<SearchMemo> memos,
  required TagHierarchy hierarchy,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _TagMemoSheet(
      title: title,
      subtitle: subtitle,
      memos: memos,
      hierarchy: hierarchy,
    ),
  );
}

class _TagMemoSheet extends StatelessWidget {
  const _TagMemoSheet({
    required this.title,
    required this.subtitle,
    required this.memos,
    required this.hierarchy,
  });

  final String title;
  final String subtitle;
  final List<SearchMemo> memos;
  final TagHierarchy hierarchy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.5,
      // useSafeArea는 위·좌·우만 피한다. 아래는 Android 내비게이션 바에
      // 가리지 않게 직접 띄운다.
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          // 카드 기본색이 시트 배경과 같아서 경계가 사라진다. 세션 상세 시트의
          // 메모처럼 surface로 칠한다.
          Theme(
            data: theme.copyWith(
              cardTheme: theme.cardTheme.copyWith(
                color: theme.colorScheme.surface,
              ),
            ),
            child: Column(
              children: [
                for (final memo in memos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MemoResultCard(
                      memo: memo,
                      hierarchy: hierarchy,
                      showChevron: false,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
