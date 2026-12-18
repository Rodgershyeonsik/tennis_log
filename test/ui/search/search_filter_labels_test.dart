import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_log/data/db/enums.dart';
import 'package:tennis_log/domain/search/search_filter.dart';
import 'package:tennis_log/ui/search/search_filter_labels.dart';

void main() {
  group('범위', () {
    test('범위별 표기', () {
      expect(searchScopeLabel(const SearchScope.all()), '전체');
      expect(
        searchScopeLabel(const SearchScope.preset(PeriodPreset.threeMonths)),
        '최근 3개월',
      );
      expect(
        searchScopeLabel(const SearchScope.preset(PeriodPreset.thisYear)),
        '올해',
      );
      expect(searchScopeLabel(const SearchScope.recentSessions(10)), '최근 10세션');
      expect(
        searchScopeLabel(
          SearchScope.custom(
            start: DateTime(2026, 7, 1),
            end: DateTime(2026, 9, 30),
          ),
        ),
        '26/7/1 – 26/9/30',
      );
    });
  });

  test('통계 제목의 평가는 토글 순서로 잇는다', () {
    const good = MemoEvaluation.good;
    const bad = MemoEvaluation.bad;

    expect(evaluationsTitleLabel({}), isEmpty);
    expect(evaluationsTitleLabel({bad}), '못함');
    expect(evaluationsTitleLabel({bad, good}), '잘함·못함');
    expect(evaluationsTitleLabel({MemoEvaluation.none}), '평가 없음');
  });

  group('요약 막대', () {
    String summaryOf(SearchFilter filter) {
      return activeFilterLabels(
        filter,
        placeNames: const {7: '남산 코트'},
      ).join(' · ');
    }

    test('기본값이면 비어 있다', () {
      expect(summaryOf(const SearchFilter()), isEmpty);
    });

    test('범위부터 시트의 순서대로 쓰고 평가는 뺀다', () {
      const filter = SearchFilter(
        conditionScores: {3},
        surfaces: {SurfaceType.clay},
        sessionTypes: {SessionType.game},
        evaluations: {MemoEvaluation.bad},
        scope: SearchScope.preset(PeriodPreset.threeMonths),
      );

      expect(summaryOf(filter), '최근 3개월 · 게임 · 클레이 · 컨디션 굿');
    });

    test('고른 순서와 상관없이 시트의 순서로 쓴다', () {
      const filter = SearchFilter(
        sessionTypes: {SessionType.practice, SessionType.game},
      );

      expect(summaryOf(filter), '게임 · 랠리 / 연습');
    });

    test('기록 없음은 무슨 조건인지 앞에 붙인다', () {
      const filter = SearchFilter(cueApplied: {null}, indoorOptions: {true});

      expect(summaryOf(filter), '실내 · 큐 기록 없음');
    });

    test('기본값도 쓰게 하면 범위와 세션 유형을 늘 쓴다', () {
      List<String> labelsOf(SearchFilter filter) {
        return activeFilterLabels(
          filter,
          placeNames: const {},
          includeDefaults: true,
        );
      }

      expect(labelsOf(const SearchFilter()), ['전체 기간', '모든 세션']);
      expect(
        labelsOf(
          const SearchFilter(
            sessionTypes: {SessionType.game},
            surfaces: {SurfaceType.clay},
          ),
        ),
        ['전체 기간', '게임', '클레이'],
      );
    });

    test('이름을 아직 모르는 장소는 건너뛴다', () {
      expect(summaryOf(const SearchFilter(placeIds: {7, 8})), '남산 코트');
    });
  });
  group('조건 잇기', () {
    test('조건 사이를 ` · `로 잇고, 보이는 글자는 그대로다', () {
      final joined = joinFilterLabels(['최근 3개월', '랠리 / 연습']);
      final visible = joined
          .replaceAll('\u2060', '')
          .replaceAll('\u00A0', ' ');
      expect(visible, '최근 3개월 · 랠리 / 연습');
    });

    testWidgets('좁은 폭에서도 줄은 조건 사이에서만 바뀐다', (tester) async {
      const labels = ['하드', '인조잔디', '클레이', '실내', '컨디션 별로', '컨디션 쏘쏘'];
      final text = joinFilterLabels(labels);
      final painter = TextPainter(
        text: TextSpan(text: text, style: const TextStyle(fontSize: 14)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 150);
      addTearDown(painter.dispose);

      final lines = painter.computeLineMetrics();
      expect(lines.length, greaterThan(1));

      final starts = <int>{0};
      var offset = 0;
      for (var i = 1; i < labels.length; i++) {
        offset = text.indexOf('· ', offset) + 2;
        starts.add(offset);
      }
      for (final line in lines.skip(1)) {
        final start = painter
            .getLineBoundary(
              painter.getPositionForOffset(Offset(0, line.baseline)),
            )
            .start;
        expect(starts, contains(start));
      }
    });
  });
}
