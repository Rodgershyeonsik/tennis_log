import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_log/data/db/enums.dart';
import 'package:tennis_log/domain/search/search_filter.dart';
import 'package:tennis_log/ui/search/search_notifier.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  SearchNotifier notifier() => container.read(searchProvider.notifier);

  test('요약 칩은 켜고 끄며 필터를 바꾸지 않는다', () {
    notifier().toggleSummaryTag(1);
    notifier().toggleSummaryTag(2);
    notifier().toggleSummaryTag(1);

    final state = container.read(searchProvider);
    expect(state.summaryTagIds, {2});
    expect(state.filter, const SearchFilter());
  });

  test('평가는 켜고 끄며 세션 조건은 그대로다', () {
    notifier().setSessionTypes({SessionType.game});
    notifier().toggleEvaluation(MemoEvaluation.good);
    notifier().toggleEvaluation(MemoEvaluation.bad);
    notifier().toggleEvaluation(MemoEvaluation.good);

    expect(
      container.read(searchProvider).filter,
      const SearchFilter(
        sessionTypes: {SessionType.game},
        evaluations: {MemoEvaluation.bad},
      ),
    );

    notifier().clearEvaluations();

    expect(
      container.read(searchProvider).filter,
      const SearchFilter(sessionTypes: {SessionType.game}),
    );
  });

  test('필터를 초기화하면 세션 조건만 기본값으로 돌아가고 평가는 남는다', () {
    notifier().applyFilter(
      const SearchFilter(
        evaluations: {MemoEvaluation.good},
        indoorOptions: {true},
        cueApplied: {null},
      ),
    );
    notifier().changeRecentSessionCount(-3);

    notifier().resetSessionConditions();

    final state = container.read(searchProvider);
    expect(
      state.filter,
      const SearchFilter(evaluations: {MemoEvaluation.good}),
    );
    expect(state.recentSessionCount, 10);
  });

  test('범위를 기간으로 바꿨다 돌아와도 마지막에 고른 N이 적용된다', () {
    notifier().selectRecentSessions();
    notifier().changeRecentSessionCount(-3);
    notifier().setScope(const SearchScope.preset(PeriodPreset.oneMonth));

    notifier().selectRecentSessions();

    expect(
      container.read(searchProvider).filter.scope,
      const SearchScope.recentSessions(7),
    );
  });

  test('최근 N세션의 N은 1에서 50까지다', () {
    notifier().changeRecentSessionCount(-100);
    expect(container.read(searchProvider).recentSessionCount, 1);

    notifier().changeRecentSessionCount(100);
    expect(container.read(searchProvider).recentSessionCount, 50);
  });

  test('세션 유형을 비우면 제한이 없는 기본값이 된다', () {
    notifier().setSessionTypes({SessionType.game, SessionType.lesson});
    notifier().setSessionTypes(const {});

    expect(container.read(searchProvider).filter, const SearchFilter());
  });

  test('장소를 고르면 표면과 실내·야외를 비운다', () {
    notifier().setSurfaces({SurfaceType.clay});
    notifier().setIndoorOptions({true});

    notifier().setPlaces({7});

    expect(
      container.read(searchProvider).filter,
      const SearchFilter(placeIds: {7}),
    );
  });
}
