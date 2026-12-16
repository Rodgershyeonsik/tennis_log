import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/db/enums.dart';
import '../../domain/search/search_aggregator.dart';
import '../../domain/search/search_filter.dart';
import 'search_state.dart';

part 'search_notifier.g.dart';

/// 조회 화면의 필터와 정렬. 탭을 바꿔도 남아 있어야 해서 keepAlive다.
@Riverpod(keepAlive: true)
class SearchNotifier extends _$SearchNotifier {
  static const minRecentSessionCount = 1;
  static const maxRecentSessionCount = 50;

  @override
  SearchState build() => const SearchState();

  /// 조건이 바뀌면 결과가 달라지므로 요약 칩으로 좁혀 본 상태도 푼다.
  void applyFilter(SearchFilter filter) {
    if (filter == state.filter) return;
    state = state.copyWith(filter: filter, summaryTagIds: const {});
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
