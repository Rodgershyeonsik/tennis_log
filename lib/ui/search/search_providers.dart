import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/place_repository.dart';
import '../../data/repositories/search_repository.dart';
import '../../domain/search/search_models.dart';
import '../../domain/search/search_stats.dart';
import '../../domain/search/tag_hierarchy.dart';
import 'search_notifier.dart';
import 'stats_notifier.dart';

part 'search_providers.g.dart';

/// 적용된 필터의 결과 메모.
///
/// 필터를 인자로 받지 않고 안에서 지켜본다. 필터가 바뀌어도 새 결과가 올 때까지
/// 이전 값이 남아서 화면이 깜빡이지 않는다.
@riverpod
Stream<List<SearchMemo>> searchResults(Ref ref) {
  final filter = ref.watch(searchProvider.select((state) => state.filter));
  return ref.watch(searchRepositoryProvider).watchMemos(filter);
}

/// "확인 완료 전 일지 N개는 빠졌어요"의 N.
@riverpod
Stream<int> searchExcludedCount(Ref ref) {
  final scope = ref.watch(searchProvider.select((state) => state.filter.scope));
  return ref.watch(searchRepositoryProvider).watchExcludedSessionCount(scope);
}

@riverpod
Stream<TagHierarchy> searchTagHierarchy(Ref ref) {
  return ref.watch(searchRepositoryProvider).watchTags().map(TagHierarchy.new);
}

/// 세션 조건에 맞는 세션의 메모 전체. 통계 탭의 세션 목록이 평가로 줄지 않도록 평가는
/// [searchStats]에서 적용한다.
@Riverpod(keepAlive: true)
Stream<List<SearchMemo>> statsMemos(Ref ref) {
  final filter = ref.watch(
    searchProvider.select((state) => state.filter.sessionOnly),
  );
  return ref.watch(searchRepositoryProvider).watchMemos(filter);
}

/// 통계 탭의 집계. 아직 읽는 중이면 null이다.
@riverpod
SearchStats? searchStats(Ref ref) {
  final memos = ref.watch(statsMemosProvider).value;
  final hierarchy = ref.watch(searchTagHierarchyProvider).value;
  final chartTagId = ref.watch(
    statsProvider.select((state) => state.chartTagId),
  );
  final evaluations = ref.watch(
    searchProvider.select((state) => state.filter.evaluations),
  );
  if (memos == null || hierarchy == null) return null;

  return SearchStats(
    memos: memos,
    hierarchy: hierarchy,
    chartTagId: chartTagId,
    evaluations: evaluations,
  );
}

/// 장소 전체, 이름 순. drift 행 클래스라 손으로 선언한다(CLAUDE.md).
final searchPlacesProvider = StreamProvider<List<Place>>((ref) {
  return ref.watch(placeRepositoryProvider).watchByName();
});

/// 장소 id별 이름. 필터 시트와 요약 막대의 표기에 쓴다.
final searchPlaceNamesProvider = Provider<Map<int, String>>((ref) {
  final places = ref.watch(searchPlacesProvider).value ?? const <Place>[];
  return {for (final place in places) place.id: place.name};
});

/// 세션 상세 시트. 일지가 지워졌으면 null이다.
@riverpod
Stream<SessionDetail?> sessionDetail(Ref ref, int sessionId) {
  return ref.watch(searchRepositoryProvider).watchSessionDetail(sessionId);
}
