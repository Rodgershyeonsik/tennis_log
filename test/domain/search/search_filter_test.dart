import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_log/data/db/enums.dart';
import 'package:tennis_log/domain/search/search_filter.dart';

void main() {
  group('필터 N', () {
    test('범위는 1로 세고 평가는 세지 않는다', () {
      const filter = SearchFilter(
        scope: SearchScope.preset(PeriodPreset.threeMonths),
        sessionTypes: {SessionType.game},
        surfaces: {SurfaceType.clay},
        conditionScores: {3},
        evaluations: {MemoEvaluation.bad},
      );

      expect(filter.sessionConditionCount, 4);
    });

    test('한 그룹에서 고른 값을 모두 센다', () {
      const filter = SearchFilter(
        sessionTypes: {SessionType.practice, SessionType.game},
      );

      expect(filter.sessionConditionCount, 2);
    });

    test('모든 그룹을 센다', () {
      const filter = SearchFilter(
        scope: SearchScope.recentSessions(5),
        sessionTypes: {SessionType.game},
        surfaces: {SurfaceType.clay},
        indoorOptions: {true},
        placeIds: {7},
        conditionScores: {null},
        cueApplied: {null},
      );

      expect(filter.sessionConditionCount, 7);
    });

    test('평가만 켜면 세션 조건은 기본값이다', () {
      const filter = SearchFilter(evaluations: {MemoEvaluation.bad});

      expect(filter.sessionConditionCount, 0);
      expect(filter.hasSessionConditions, isFalse);
    });
  });

  test('초기화하면 평가만 남는다', () {
    const filter = SearchFilter(
      evaluations: {MemoEvaluation.good},
      indoorOptions: {true},
      cueApplied: {null},
    );

    expect(
      filter.sessionReset,
      const SearchFilter(evaluations: {MemoEvaluation.good}),
    );
  });
}
