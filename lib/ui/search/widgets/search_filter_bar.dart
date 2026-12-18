import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../search_filter_labels.dart';
import '../search_notifier.dart';
import '../search_providers.dart';
import '../sheets/filter_sheet.dart';

/// 조회 화면 상단의 필터 버튼과, 걸린 세션 조건을 보여주는 요약 막대.
class SearchFilterBar extends ConsumerWidget {
  const SearchFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(searchProvider.select((state) => state.filter));
    final count = filter.sessionConditionCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilterChip(
            avatar: const Icon(Icons.tune),
            label: Text(count == 0 ? '필터' : '필터 $count'),
            selected: count > 0,
            onSelected: (_) => showFilterSheet(context),
          ),
          if (filter.hasSessionConditions)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: _SummaryBar(
                text: joinFilterLabels(
                  activeFilterLabels(
                    filter,
                    placeNames: ref.watch(searchPlaceNamesProvider),
                  ),
                ),
                onTap: () => showFilterSheet(context),
                onReset: ref
                    .read(searchProvider.notifier)
                    .resetSessionConditions,
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  const _SummaryBar({
    required this.text,
    required this.onTap,
    required this.onReset,
  });

  final String text;
  final VoidCallback onTap;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          // 버튼 안쪽 여백(12)과 합쳐 왼쪽과 같은 16이 된다.
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: TextButton(onPressed: onReset, child: const Text('필터 초기화')),
          ),
        ],
      ),
    );
  }
}
