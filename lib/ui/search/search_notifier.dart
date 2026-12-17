import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/db/enums.dart';
import '../../domain/search/search_aggregator.dart';
import '../../domain/search/search_filter.dart';
import '../../domain/search/search_models.dart';
import 'search_state.dart';

part 'search_notifier.g.dart';

/// 조회 화면의 필터와 정렬. 탭을 바꿔도 남아 있어야 해서 keepAlive다.
@Riverpod(keepAlive: true)
class SearchNotifier extends _$SearchNotifier {
  static const minRecentSessionCount = 1;
  static const maxRecentSessionCount = 50;

  /// 조건이 바뀐 뒤 아직 [keepSummaryTagsIn]으로 추리지 않았는지. 결과는 일지를 고쳐도
  /// 새로 오므로, 조건이 바뀌어서 온 결과를 구분한다.
  bool _filterChanged = false;

  @override
  SearchState build() => const SearchState();

  /// 요약 칩으로 좁혀 본 태그는 풀지 않는다. 새 결과가 오면 [keepSummaryTagsIn]이
  /// 추린다.
  void applyFilter(SearchFilter filter) {
    // 같은 조건이면 새 결과가 오지 않는다.
    if (filter == state.filter) return;
    _filterChanged = true;
    state = state.copyWith(filter: filter);
  }

  /// 세션 조건만 기본값으로 되돌린다. 평가는 남긴다.
  void resetSessionConditions() {
    applyFilter(state.filter.sessionReset);
    state = state.copyWith(
      recentSessionCount: SearchState.defaultRecentSessionCount,
    );
  }

  void setScope(SearchScope scope) {
    applyFilter(state.filter.copyWith(scope: scope));
  }

  /// 범위를 최근 N세션으로 바꾼다. N은 마지막에 고른 값이다.
  void selectRecentSessions() {
    setScope(SearchScope.recentSessions(state.recentSessionCount));
  }

  /// 최근 N세션의 N을 [delta]만큼 바꾼다. 화면이 다시 그려지기 전에 연달아 눌러도
  /// 빠지지 않도록, 화면의 값이 아니라 지금 상태에 더한다.
  void changeRecentSessionCount(int delta) {
    state = state.copyWith(
      recentSessionCount: (state.recentSessionCount + delta).clamp(
        minRecentSessionCount,
        maxRecentSessionCount,
      ),
    );
    selectRecentSessions();
  }

  /// 빈 집합이면 `모든 세션`이다.
  void setSessionTypes(Set<SessionType> sessionTypes) {
    applyFilter(state.filter.copyWith(sessionTypes: sessionTypes));
  }

  void setSurfaces(Set<SurfaceType> surfaces) {
    applyFilter(state.filter.copyWith(surfaces: surfaces));
  }

  void setIndoorOptions(Set<bool> indoorOptions) {
    applyFilter(state.filter.copyWith(indoorOptions: indoorOptions));
  }

  /// 장소를 고르면 표면과 실내·야외는 장소가 정하므로 고른 값을 비운다.
  void setPlaces(Set<int> placeIds) {
    final filter = state.filter;
    applyFilter(
      placeIds.isEmpty
          ? filter.copyWith(placeIds: placeIds)
          : filter.copyWith(
              placeIds: placeIds,
              surfaces: const {},
              indoorOptions: const {},
            ),
    );
  }

  void setConditionScores(Set<int?> conditionScores) {
    applyFilter(state.filter.copyWith(conditionScores: conditionScores));
  }

  void setCueApplied(Set<CueApplied?> cueApplied) {
    applyFilter(state.filter.copyWith(cueApplied: cueApplied));
  }

  void toggleEvaluation(MemoEvaluation value) {
    final evaluations = state.filter.evaluations;
    applyFilter(
      state.filter.copyWith(
        evaluations: evaluations.contains(value)
            ? evaluations.difference({value})
            : {...evaluations, value},
      ),
    );
  }

  void clearEvaluations() {
    applyFilter(state.filter.copyWith(evaluations: const {}));
  }

  /// 조건이 바뀐 뒤 처음 온 결과 [memos]에 없는 태그를 좁혀 보기에서 뺀다. 뺀 태그는
  /// 나중에 다시 나타나도 꺼져 있다.
  ///
  /// 일지를 고쳐서 온 결과면 빼지 않는다. 고친 일지는 태그 확인을 마칠 때까지 결과에서
  /// 빠져서, 태그를 그대로 두어도 칩이 잠시 없어질 수 있다.
  void keepSummaryTagsIn(List<SearchMemo> memos) {
    if (!_filterChanged) return;
    _filterChanged = false;

    final resultTagIds = {for (final memo in memos) ...memo.tagIds};
    state = state.copyWith(
      summaryTagIds: state.summaryTagIds.intersection(resultTagIds),
    );
  }

  void toggleSummaryTag(int tagId) {
    final tagIds = state.summaryTagIds;
    state = state.copyWith(
      summaryTagIds: tagIds.contains(tagId)
          ? tagIds.difference({tagId})
          : {...tagIds, tagId},
    );
  }

  void toggleSummary() {
    state = state.copyWith(summaryExpanded: !state.summaryExpanded);
  }

  void toggleMemoSort() {
    state = state.copyWith(
      memoSort: state.memoSort == MemoSort.newest
          ? MemoSort.oldest
          : MemoSort.newest,
    );
  }
}
