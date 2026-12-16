import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/search/search_aggregator.dart';
import '../../domain/search/search_filter.dart';

part 'search_state.freezed.dart';

/// 조회 화면의 상태. 앱을 다시 시작하면 초기값으로 돌아간다.
@freezed
abstract class SearchState with _$SearchState {
  static const defaultRecentSessionCount = 10;

  const factory SearchState({
    @Default(SearchFilter()) SearchFilter filter,
    @Default(MemoSort.newest) MemoSort memoSort,
    @Default(false) bool summaryExpanded,

    /// 요약 칩으로 좁혀 보는 태그. 필터가 아니라 결과 안에서의 보기 상태다.
    @Default(<int>{}) Set<int> summaryTagIds,

    /// 마지막으로 고른 최근 N세션의 N. 범위를 바꿨다가 돌아와도 남아 있다.
    @Default(SearchState.defaultRecentSessionCount) int recentSessionCount,
  }) = _SearchState;
}
