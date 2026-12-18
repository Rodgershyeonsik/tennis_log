import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/enums.dart';
import '../../../domain/search/search_filter.dart';
import '../../../domain/search/search_stats.dart';
import '../../core/labels.dart';
import '../../core/widgets/app_choice_chips.dart';
import '../../core/widgets/app_multi_choice_chips.dart';
import '../../core/widgets/entry_card.dart';
import '../../core/widgets/form_section.dart';
import '../search_filter_labels.dart';
import '../search_notifier.dart';
import '../search_providers.dart';
import 'multi_pick_sheet.dart';

/// 필터 시트. 세션 조건만 다루고, 고르는 즉시 조회 결과에 적용한다.
///
/// 내비게이션 바까지 덮도록 루트 내비게이터에 띄운다. 탭 안의 내비게이터에 띄우면
/// 시트가 바 뒤로 들어간다.
Future<void> showFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _FilterSheet(),
  );
}

enum _ScopeKind {
  all('전체'),
  period('기간'),
  recentSessions('최근 N세션');

  const _ScopeKind(this.label);

  final String label;

  static _ScopeKind of(SearchScope scope) {
    return switch (scope) {
      SearchScopeAll() => all,
      SearchScopePreset() || SearchScopeCustom() => period,
      SearchScopeRecentSessions() => recentSessions,
    };
  }
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final filter = ref.watch(searchProvider.select((state) => state.filter));
    final notifier = ref.read(searchProvider.notifier);

    final placePicked = filter.placeIds.isNotEmpty;
    final placeHint = placePicked ? '특정 장소를 고르면 선택할 수 없어요' : null;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text('필터', style: theme.textTheme.titleMedium),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('닫기'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  const _ScopeSection(),
                  const EntryGap(),
                  FormSection(
                    label: '세션 유형',
                    child: AppMultiChoiceChips<SessionType>(
                      leading: FilterChip(
                        label: const Text('모든 세션'),
                        selected: filter.sessionTypes.isEmpty,
                        onSelected: (_) => notifier.setSessionTypes(const {}),
                      ),
                      chips: {
                        for (final value in SessionType.values)
                          value: value.label,
                      },
                      selected: filter.sessionTypes,
                      onChanged: notifier.setSessionTypes,
                    ),
                  ),
                  const EntryGap(),
                  const Divider(),
                  const EntryGap(),
                  FormSection(
                    label: '코트 표면',
                    hint: placeHint,
                    child: AppMultiChoiceChips<SurfaceType>(
                      enabled: !placePicked,
                      chips: {
                        for (final value in SurfaceType.values)
                          value: value.label,
                      },
                      selected: filter.surfaces,
                      onChanged: notifier.setSurfaces,
                    ),
                  ),
                  const EntryGap(),
                  FormSection(
                    label: '실내·야외',
                    hint: placeHint,
                    child: AppMultiChoiceChips<bool>(
                      enabled: !placePicked,
                      chips: {
                        for (final value in const [true, false])
                          value: indoorFilterLabel(value),
                      },
                      selected: filter.indoorOptions,
                      onChanged: notifier.setIndoorOptions,
                    ),
                  ),
                  const EntryGap(),
                  FormSection(
                    label: '특정 장소',
                    child: _PlaceChip(placeIds: filter.placeIds),
                  ),
                  const EntryGap(),
                  FormSection(
                    label: '컨디션',
                    child: AppMultiChoiceChips<int?>(
                      chips: {
                        for (final value in const [1, 2, 3, null])
                          value: conditionFilterLabel(value),
                      },
                      selected: filter.conditionScores,
                      onChanged: notifier.setConditionScores,
                    ),
                  ),
                  const EntryGap(),
                  FormSection(
                    label: '큐 적용',
                    child: AppMultiChoiceChips<CueApplied?>(
                      chips: {
                        for (final value in const [...CueApplied.values, null])
                          value: cueAppliedFilterLabel(value),
                      },
                      selected: filter.cueApplied,
                      onChanged: notifier.setCueApplied,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4, right: 8),
                      child: Text(
                        joinFilterLabels(
                          activeFilterLabels(
                            filter,
                            placeNames: ref.watch(searchPlaceNamesProvider),
                            includeDefaults: true,
                          ),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Expanded(child: _ResultCount()),
                        TextButton(
                          onPressed: notifier.resetSessionConditions,
                          child: const Text('필터 초기화'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ScopeSection extends ConsumerWidget {
  const _ScopeSection();

  /// 취소하면 지금 범위를 그대로 둔다.
  Future<void> _pickDateRange(
    BuildContext context,
    SearchScope scope,
    SearchNotifier notifier,
  ) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: scope is SearchScopeCustom
          ? DateTimeRange(start: scope.start, end: scope.end)
          : null,
    );
    if (picked == null) return;
    notifier.setScope(SearchScope.custom(start: picked.start, end: picked.end));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(
      searchProvider.select((state) => state.filter.scope),
    );
    final recentCount = ref.watch(
      searchProvider.select((state) => state.recentSessionCount),
    );
    final notifier = ref.read(searchProvider.notifier);
    final kind = _ScopeKind.of(scope);

    return FormSection(
      label: '범위',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          AppChoiceChips<_ScopeKind>(
            chips: [
              for (final value in _ScopeKind.values)
                AppChip(value, value.label),
            ],
            value: kind,
            // 고른 칩을 다시 누르면 null이 오고, 전체로 돌아간다.
            onChanged: (value) => switch (value) {
              null ||
              _ScopeKind.all => notifier.setScope(const SearchScope.all()),
              _ScopeKind.period => notifier.setScope(
                const SearchScope.preset(PeriodPreset.oneMonth),
              ),
              _ScopeKind.recentSessions => notifier.selectRecentSessions(),
            },
          ),
          if (kind == _ScopeKind.period)
            AppChoiceChips<PeriodPreset>(
              chips: [
                for (final value in PeriodPreset.values)
                  AppChip(value, value.label),
              ],
              value: scope is SearchScopePreset ? scope.preset : null,
              // 기간은 비울 수 없다. 같은 칩을 다시 눌러도 그대로 둔다.
              onChanged: (value) {
                if (value != null) notifier.setScope(SearchScope.preset(value));
              },
              trailing: ChoiceChip(
                label: Text(
                  scope is SearchScopeCustom
                      ? searchScopeLabel(scope)
                      : '직접 지정',
                ),
                selected: scope is SearchScopeCustom,
                onSelected: (_) => _pickDateRange(context, scope, notifier),
              ),
            ),
          if (kind == _ScopeKind.recentSessions)
            _RecentCountStepper(
              value: recentCount,
              onChanged: notifier.changeRecentSessionCount,
            ),
        ],
      ),
    );
  }
}

/// 장소 선택 버튼. 고르면 장소 이름이 나오고, 그 길이만큼 늘어난다. 시트 폭을 넘으면
/// 말줄임한다.
class _PlaceChip extends ConsumerWidget {
  const _PlaceChip({required this.placeIds});

  final Set<int> placeIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(searchPlaceNamesProvider);
    final picked = placeIds.isNotEmpty;

    return FilterChip(
      avatar: picked ? null : const Icon(Icons.add),
      label: Text(
        picked ? [for (final id in placeIds) ?names[id]].join(', ') : '장소 선택',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      selected: picked,
      onSelected: (_) => showPlaceFilterSheet(
        context,
        selected: placeIds,
        onChanged: ref.read(searchProvider.notifier).setPlaces,
      ),
    );
  }
}

/// 지금 조건의 세션 수와 메모 수. 다시 세는 동안에는 이전 값이 남는다.
class _ResultCount extends ConsumerWidget {
  const _ResultCount();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sessionMemos = ref.watch(statsMemosProvider).value;
    final memos = ref.watch(searchResultsProvider).value;

    return Text.rich(
      TextSpan(
        text: '조회 결과',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
        children: [
          if (sessionMemos != null && memos != null) ...[
            const TextSpan(text: ' · '),
            TextSpan(
              text:
                  '세션 ${SearchStats.sessionsOf(sessionMemos).length}개'
                  ' · 메모 ${memos.length}개',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecentCountStepper extends StatelessWidget {
  const _RecentCountStepper({required this.value, required this.onChanged});

  final int value;

  /// 늘리면 1, 줄이면 -1을 넘긴다.
  final ValueChanged<int> onChanged;

  static const _buttonSize = 32.0;

  /// 보이는 버튼은 작아도 누르는 영역은 48dp다.
  static const _tapPadding = (kMinInteractiveDimension - _buttonSize) / 2;

  static final _buttonStyle = IconButton.styleFrom(
    fixedSize: const Size.square(_buttonSize),
    minimumSize: Size.zero,
    padding: EdgeInsets.zero,
    iconSize: 18,
    visualDensity: VisualDensity.standard,
    tapTargetSize: MaterialTapTargetSize.padded,
  );

  @override
  Widget build(BuildContext context) {
    // 누르는 영역의 여백만큼 당겨서 버튼의 왼쪽 끝을 위의 칩과 맞춘다.
    return Transform.translate(
      offset: const Offset(-_tapPadding, 0),
      child: Row(
        children: [
          // tonal의 배경색이 선택된 칩과 같은 secondaryContainer다.
          IconButton.filledTonal(
            style: _buttonStyle,
            tooltip: '세션 수 줄이기',
            onPressed: value > SearchNotifier.minRecentSessionCount
                ? () => onChanged(-1)
                : null,
            icon: const Icon(Icons.remove),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48),
            child: Text(
              '$value세션',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          IconButton.filledTonal(
            style: _buttonStyle,
            tooltip: '세션 수 늘리기',
            onPressed: value < SearchNotifier.maxRecentSessionCount
                ? () => onChanged(1)
                : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
