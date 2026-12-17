import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_log/app/theme.dart';
import 'package:tennis_log/data/db/app_database.dart';
import 'package:tennis_log/data/db/database_provider.dart';
import 'package:tennis_log/data/db/enums.dart';
import 'package:tennis_log/data/repositories/tag_repository.dart';
import 'package:tennis_log/domain/search/search_filter.dart';
import 'package:tennis_log/ui/search/search_notifier.dart';
import 'package:tennis_log/ui/search/search_page.dart';
import 'package:tennis_log/ui/search/widgets/evaluation_count.dart';
import 'package:tennis_log/ui/search/widgets/memo_result_card.dart';
import 'package:tennis_log/ui/search/widgets/session_trend_card.dart';
import 'package:tennis_log/ui/search/widgets/tag_chip_section.dart';
import 'package:tennis_log/ui/search/widgets/tag_summary_chip.dart';

/// 조회 화면의 태그 통계 탭: 차트 카드와 태그 칩 영역.
void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  Future<void> closePage(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
    await tester.runAsync(() => db.close());
  }

  Future<int> addSession(
    DateTime date, {
    String? place,
    SessionStatus status = SessionStatus.complete,
    bool tagReviewed = true,
  }) {
    return db
        .into(db.sessions)
        .insert(
          SessionsCompanion.insert(
            date: date,
            placeNameSnapshot: Value(place),
            status: Value(status),
            tagReviewed: Value(tagReviewed),
          ),
        );
  }

  Future<void> addMemo(
    int sessionId,
    String content, {
    int orderIndex = 0,
    MemoEvaluation evaluation = MemoEvaluation.none,
    List<String> tags = const [],
  }) async {
    final memoId = await db
        .into(db.memos)
        .insert(
          MemosCompanion.insert(
            sessionId: sessionId,
            content: content,
            orderIndex: orderIndex,
            evaluation: Value(evaluation),
            evaluationStatus: const Value(EvaluationStatus.confirmed),
          ),
        );
    for (final name in tags) {
      final tag = await TagRepository(db).findByName(name);
      await db
          .into(db.memoTags)
          .insert(
            MemoTagsCompanion.insert(
              memoId: memoId,
              tagId: tag!.id,
              source: MemoTagSource.manual,
              status: MemoTagStatus.confirmed,
            ),
          );
    }
  }

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.light(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('태그 통계'));
    await tester.pumpAndSettle();
  }

  /// 메모가 하나씩 있는 세션 [count]개. 10/1부터 하루씩이다.
  Future<List<int>> addSessions(int count) async {
    final ids = <int>[];
    for (var i = 0; i < count; i++) {
      final id = await addSession(DateTime(2026, 10, 1 + i));
      await addMemo(id, '메모 $i', evaluation: MemoEvaluation.good);
      ids.add(id);
    }
    return ids;
  }

  Finder chartTagButton() => find.byWidgetPredicate(
    (widget) => widget is PopupMenuButton && widget.tooltip == '차트 태그 선택',
  );

  Future<void> pickChartTag(WidgetTester tester, String label) async {
    await tester.tap(chartTagButton());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(label).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> applyFilter(WidgetTester tester, SearchFilter filter) async {
    ProviderScope.containerOf(tester.element(find.byType(SearchPage)))
        .read(searchProvider.notifier)
        .applyFilter(filter);
    await tester.pumpAndSettle();
  }

  Finder chartList() => find.byWidgetPredicate(
    (widget) => widget is ListView && widget.scrollDirection == Axis.horizontal,
  );

  double chartOffset(WidgetTester tester) {
    return tester.widget<ListView>(chartList()).controller!.offset;
  }

  /// 선택한 세션 줄의 good, bad, ?, none 건수.
  List<int> selectedCounts(WidgetTester tester) {
    return [
      for (final widget in tester.widgetList<EvaluationCount>(
        find.descendant(
          of: find.byType(SessionTrendCard),
          matching: find.byType(EvaluationCount),
        ),
      ))
        widget.count,
    ];
  }

  /// 최신 세션(일요일 10/11)과 그 전 세션.
  Future<void> addTagged() async {
    final older = await addSession(DateTime(2026, 10, 10));
    await addMemo(older, '포핸드', evaluation: MemoEvaluation.bad, tags: ['포핸드']);
    final newer = await addSession(DateTime(2026, 10, 11));
    await addMemo(newer, '서브', evaluation: MemoEvaluation.good, tags: ['서브']);
    await addMemo(newer, '기타', orderIndex: 1);
  }

  testWidgets('기간과 최신 세션의 평가 건수를 0까지 보여준다', (tester) async {
    await addTagged();
    await pumpPage(tester);

    expect(find.text('26/10/10 – 26/10/11'), findsOneWidget);
    expect(find.text('26/10/11 일'), findsOneWidget);
    expect(selectedCounts(tester), [1, 0, 0, 1]);
    expect(find.text('10/10'), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('세션이 하나면 기간에 날짜 하나만 쓴다', (tester) async {
    await addSessions(1);
    await pumpPage(tester);

    expect(find.text('26/10/1'), findsOneWidget);
    expect(find.textContaining('–'), findsNothing);

    await closePage(tester);
  });

  testWidgets('열을 누르면 선택되고 차트 태그를 바꿔도 유지된다', (tester) async {
    await addTagged();
    await pumpPage(tester);

    await tester.tap(find.text('10/10'));
    await tester.pumpAndSettle();
    expect(find.text('26/10/10 토'), findsOneWidget);
    expect(selectedCounts(tester), [0, 1, 0, 0]);

    await pickChartTag(tester, '#서브');
    expect(find.text('26/10/10 토'), findsOneWidget);
    expect(selectedCounts(tester), [0, 0, 0, 0]);
    expect(find.text('10/11'), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('드롭다운은 기술·상황만, 자식을 부모 아래에 들여 보여준다', (tester) async {
    await addTagged();
    await pumpPage(tester);
    await tester.tap(chartTagButton());
    await tester.pumpAndSettle();

    // 메뉴 뒤의 태그 칩 영역에도 카테고리 이름이 있어서 메뉴 안에서 찾는다.
    Finder menuText(String label) => find.descendant(
      of: find.byWidgetPredicate((w) => w is PopupMenuItem),
      matching: find.text(label),
    );
    expect(menuText('기술'), findsOneWidget);
    expect(menuText('상황'), findsOneWidget);
    expect(menuText('폼'), findsNothing);
    final parent = tester.getTopLeft(find.text('#발리'));
    final child = tester.getTopLeft(find.text('#백발리'));
    expect(child.dx, greaterThan(parent.dx));
    expect(child.dy, greaterThan(parent.dy));

    // 메뉴는 버튼 아래에 버튼 오른쪽 끝에 맞춰 열린다.
    final button = tester.getRect(chartTagButton());
    final item = tester.getRect(
      find.ancestor(
        of: find.text('태그 전체').last,
        matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
      ),
    );
    expect(item.right, moreOrLessEquals(button.right));
    // 버튼은 알약 크기만 차지하고 카드 안쪽 오른쪽 끝에 붙는다.
    expect(button.right, tester.getRect(find.byType(Card)).right - 12);
    expect(button.width, lessThan(180));
    expect(item.top, greaterThan(button.bottom));

    // 바깥을 누르면 바뀌지 않고 닫힌다.
    await tester.tapAt(const Offset(10, 890));
    await tester.pumpAndSettle();
    expect(find.text('태그 전체'), findsOneWidget);
    expect(find.text('#발리'), findsNothing);

    await pickChartTag(tester, '#서브');
    expect(find.text('#서브'), findsOneWidget);
    await pickChartTag(tester, '태그 전체');
    expect(find.text('태그 전체'), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('열이 다 들어가면 스크롤 안내를 숨기고 왼쪽부터 채운다', (tester) async {
    await addSessions(3);
    await pumpPage(tester);

    expect(find.textContaining('좌우로 밀어서'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(tester.getCenter(find.text('10/1')).dx, lessThan(100));

    await closePage(tester);
  });

  testWidgets('처음엔 오른쪽 끝이고 태그만 바꾸면 스크롤을 유지한다', (tester) async {
    await addSessions(12);
    await pumpPage(tester);

    expect(find.text('10/12'), findsOneWidget);
    expect(find.text('10/1'), findsNothing);
    expect(find.textContaining('좌우로 밀어서'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    await tester.drag(chartList(), const Offset(100, 0));
    await tester.pumpAndSettle();
    final offset = chartOffset(tester);
    expect(offset, greaterThan(0));
    // 오른쪽 흐림과 '세션 보기'
    expect(find.byIcon(Icons.chevron_right), findsNWidgets(2));

    await pickChartTag(tester, '#서브');
    expect(chartOffset(tester), offset);

    await tester.tap(find.textContaining('메모 12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('태그 통계'));
    await tester.pumpAndSettle();
    expect(chartOffset(tester), offset);
    expect(find.text('#서브'), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('세션 목록이 바뀌면 최신 세션과 오른쪽 끝으로 돌아간다', (tester) async {
    final ids = await addSessions(12);
    await pumpPage(tester);
    await tester.drag(chartList(), const Offset(400, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10/2'));
    await tester.pumpAndSettle();
    expect(find.text('26/10/2 금'), findsOneWidget);

    await tester.runAsync(() async {
      await (db.delete(db.sessions)..where((t) => t.id.equals(ids.last))).go();
    });
    await tester.pumpAndSettle();

    expect(find.text('26/10/11 일'), findsOneWidget);
    expect(chartOffset(tester), 0);

    await closePage(tester);
  });

  Future<void> tapEvaluation(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip(label));
    await tester.pumpAndSettle();
  }

  testWidgets('평가를 켜면 그 평가만 세고 세션과 선택은 그대로다', (tester) async {
    await addTagged();
    await pumpPage(tester);
    await tester.tap(find.text('10/10'));
    await tester.pumpAndSettle();

    await tapEvaluation(tester, '잘함');

    expect(find.text('26/10/10 – 26/10/11'), findsOneWidget);
    expect(find.text('26/10/10 토'), findsOneWidget);
    expect(selectedCounts(tester), [0]);
    expect(find.text('잘함 메모 1건에 달린 태그'), findsOneWidget);
    expect(find.textContaining('적용되지 않아요'), findsNothing);

    await tapEvaluation(tester, '못함');

    expect(selectedCounts(tester), [0, 1]);
    expect(find.text('잘함·못함 메모 2건에 달린 태그'), findsOneWidget);

    await pickChartTag(tester, '#포핸드');
    expect(find.text('#포핸드 잘함·못함 메모 1건에 같이 달린 태그'), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('평가는 두 탭이 함께 쓴다', (tester) async {
    await addTagged();
    await pumpPage(tester);
    await tapEvaluation(tester, '잘함');

    expect(find.widgetWithText(Tab, '메모 1'), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('세션 보기는 고른 태그와 평가의 메모를 먼저 보여주고 나머지는 접는다', (tester) async {
    final id = await addSession(DateTime(2026, 10, 10));
    await addMemo(id, '못한 서브', evaluation: MemoEvaluation.bad, tags: ['서브']);
    await addMemo(
      id,
      '잘한 포핸드',
      orderIndex: 1,
      evaluation: MemoEvaluation.good,
      tags: ['포핸드'],
    );
    await addMemo(
      id,
      '못한 포핸드',
      orderIndex: 2,
      evaluation: MemoEvaluation.bad,
      tags: ['포핸드'],
    );
    await pumpPage(tester);
    await pickChartTag(tester, '#포핸드');
    await tapEvaluation(tester, '못함');
    await tester.tap(find.text('세션 보기'));
    await tester.pumpAndSettle();

    expect(find.text('#포핸드 못함 메모 1'), findsOneWidget);
    expect(find.text('못한 포핸드'), findsOneWidget);
    expect(find.text('못한 서브'), findsNothing);

    await tester.tap(find.text('같은 세션 다른 메모 2개 펼쳐보기'));
    await tester.pumpAndSettle();
    expect(find.text('못한 서브'), findsOneWidget);
    expect(find.text('잘한 포핸드'), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('세션 보기는 맞는 메모가 없으면 0건으로 쓰고 나머지를 접는다', (tester) async {
    await addSessions(1);
    await pumpPage(tester);
    await tapEvaluation(tester, '못함');
    await tester.tap(find.text('세션 보기'));
    await tester.pumpAndSettle();

    expect(find.text('못함 메모 0'), findsOneWidget);
    expect(find.text('같은 세션 다른 메모 1개 펼쳐보기'), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('평가를 바꿔도 차트 스크롤을 유지한다', (tester) async {
    await addSessions(12);
    await pumpPage(tester);
    await tester.drag(chartList(), const Offset(100, 0));
    await tester.pumpAndSettle();
    final offset = chartOffset(tester);
    expect(offset, greaterThan(0));

    await tapEvaluation(tester, '못함');

    expect(chartOffset(tester), offset);

    await closePage(tester);
  });

  testWidgets('세션이 없으면 토글을 숨기고, 조건도 없으면 문구만 보여준다', (tester) async {
    await pumpPage(tester);

    expect(find.text('조건에 맞는 세션이 없어요.'), findsOneWidget);
    expect(find.text('필터 초기화'), findsNothing);
    expect(find.byTooltip('못함'), findsNothing);

    await closePage(tester);
  });

  testWidgets('세션 보기는 모든 메모를 펼친 세션 상세 시트를 연다', (tester) async {
    await addTagged();
    await pumpPage(tester);
    await tester.tap(find.text('세션 보기'));
    await tester.pumpAndSettle();

    expect(find.text('메모 2'), findsOneWidget);
    expect(find.text('선택한 메모'), findsNothing);

    await closePage(tester);
  });

  testWidgets('세션이 없으면 안내하고 필터 초기화로 돌아온다', (tester) async {
    await addTagged();
    await pumpPage(tester);
    await applyFilter(
      tester,
      const SearchFilter(sessionTypes: {SessionType.lesson}),
    );

    expect(find.text('조건에 맞는 세션이 없어요.'), findsOneWidget);
    expect(find.text('세션별 평가 추이'), findsNothing);

    // 요약 막대와 빈 상태에 하나씩 있다.
    await tester.tap(find.text('필터 초기화').last);
    await tester.pumpAndSettle();
    expect(find.text('세션별 평가 추이'), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('좁은 폭과 큰 글씨에서도 넘치지 않는다', (tester) async {
    await addSessions(12);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpPage(tester);
    tester.view.physicalSize = const Size(340, 700);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    await closePage(tester);
  });

  /// 칩 이름 순서. 칩 라벨은 `이름 건수 ·`로 시작한다.
  List<String> chipNames(WidgetTester tester) {
    return [
      for (final chip in tester.widgetList<TagSummaryChip>(
        find.byType(TagSummaryChip),
      ))
        chip.item.name,
    ];
  }

  Future<void> tapChip(WidgetTester tester, String name) async {
    final chip = find.byWidgetPredicate(
      (widget) => widget is TagSummaryChip && widget.item.name == name,
    );
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  group('같이 달린 태그', () {
    /// A(10/3, 포핸드·짧은공, 못함), B(11/4, 포핸드·짧은공, 잘함),
    /// C(11/4, 포핸드·탑스핀, 잘함), 포핸드 없는 메모 하나.
    Future<void> addForehands() async {
      final older = await addSession(DateTime(2026, 10, 3));
      await addMemo(
        older,
        '짧은 공 포핸드 A',
        evaluation: MemoEvaluation.bad,
        tags: ['포핸드', '짧은공'],
      );
      final newer = await addSession(DateTime(2026, 11, 4));
      await addMemo(
        newer,
        '짧은 공 포핸드 B',
        evaluation: MemoEvaluation.good,
        tags: ['포핸드', '짧은공'],
      );
      await addMemo(
        newer,
        '탑스핀 포핸드 C',
        orderIndex: 1,
        evaluation: MemoEvaluation.good,
        tags: ['포핸드', '탑스핀'],
      );
      await addMemo(newer, '서브', orderIndex: 2, tags: ['서브']);
    }

    testWidgets('차트 태그 자신은 빼고 카테고리별로 보여준다', (tester) async {
      await addForehands();
      await pumpPage(tester);
      await pickChartTag(tester, '#포핸드');

      expect(find.text('#포핸드 메모 3건에 같이 달린 태그'), findsOneWidget);
      expect(find.text('정렬'), findsNothing);
      expect(chipNames(tester), ['탑스핀', '짧은공']);
      Finder category(String label) => find.descendant(
        of: find.byType(TagChipSection),
        matching: find.text(label),
      );
      expect(category('기술'), findsOneWidget);
      expect(category('상황'), findsOneWidget);

      await closePage(tester);
    });

    testWidgets('칩을 누르면 두 태그가 함께 달린 메모를 최신순으로 보여준다', (tester) async {
      await addForehands();
      await pumpPage(tester);
      await pickChartTag(tester, '#포핸드');
      await tapChip(tester, '짧은공');

      expect(find.text('#포핸드  #짧은공'), findsOneWidget);
      expect(find.text('메모 2 · 26/10/3 – 26/11/4'), findsOneWidget);
      final cards = tester
          .widgetList<MemoResultCard>(find.byType(MemoResultCard))
          .toList();
      expect(cards.map((card) => card.memo.content), [
        '짧은 공 포핸드 B',
        '짧은 공 포핸드 A',
      ]);
      expect(cards.every((card) => !card.showChevron), isTrue);

      await closePage(tester);
    });

    testWidgets('같이 달린 태그가 없으면 안내한다', (tester) async {
      final id = await addSession(DateTime(2026, 10, 3));
      await addMemo(id, '포핸드', tags: ['포핸드']);
      await pumpPage(tester);
      await pickChartTag(tester, '#포핸드');

      expect(find.text('같이 달린 태그가 없어요.'), findsOneWidget);

      await closePage(tester);
    });
  });

  group('전체 메모에 달린 태그', () {
    testWidgets('기술·폼·상황만 세고 칩을 누르면 그 태그의 메모를 보여준다', (tester) async {
      final id = await addSession(DateTime(2026, 10, 3));
      await addMemo(id, '포핸드 유닛턴', tags: ['포핸드', '유닛턴']);
      await addMemo(id, '스플릿 더위', orderIndex: 1, tags: ['스플릿', '더위']);
      await pumpPage(tester);

      expect(find.text('전체 메모 2건에 달린 태그'), findsOneWidget);
      expect(chipNames(tester), ['포핸드', '유닛턴']);

      await tapChip(tester, '유닛턴');
      // 카드의 태그에도 `#유닛턴`이 있어서 가운데 정렬한 제목으로 찾는다.
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data == '#유닛턴' &&
              widget.textAlign == TextAlign.center,
        ),
        findsOneWidget,
      );
      expect(find.text('메모 1 · 26/10/3'), findsOneWidget);
      expect(find.byType(MemoResultCard), findsOneWidget);

      await closePage(tester);
    });

    testWidgets('정렬을 바꾸면 칩 순서가 바뀌고 탭을 다녀와도 유지된다', (tester) async {
      // 서브(잘함 1, 못함 3), 포핸드(잘함 2, 못함 2), 백핸드(잘함 2).
      final id = await addSession(DateTime(2026, 10, 3));
      var order = 0;
      Future<void> add(String tag, MemoEvaluation evaluation, int count) async {
        for (var i = 0; i < count; i++) {
          await addMemo(
            id,
            '$tag ${order++}',
            orderIndex: order,
            evaluation: evaluation,
            tags: [tag],
          );
        }
      }

      await add('서브', MemoEvaluation.good, 1);
      await add('서브', MemoEvaluation.bad, 3);
      await add('포핸드', MemoEvaluation.good, 2);
      await add('포핸드', MemoEvaluation.bad, 2);
      await add('백핸드', MemoEvaluation.good, 2);
      await pumpPage(tester);

      expect(chipNames(tester), ['서브', '포핸드', '백핸드']);

      Future<void> pickSort(String label) async {
        await tester.tap(find.byTooltip('정렬'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await pickSort('잘함 순');
      expect(chipNames(tester), ['포핸드', '백핸드', '서브']);

      await pickSort('못함 순');
      expect(chipNames(tester), ['서브', '포핸드', '백핸드']);
      expect(find.text('못함 순'), findsOneWidget);

      await tester.tap(find.text('메모 10'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('태그 통계'));
      await tester.pumpAndSettle();
      expect(find.text('못함 순'), findsOneWidget);

      await closePage(tester);
    });

    testWidgets('평가를 하나만 켜면 정렬을 숨기고 끄면 고른 정렬로 돌아온다', (tester) async {
      await addTagged();
      await pumpPage(tester);
      await tester.tap(find.byTooltip('정렬'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('못함 순').last);
      await tester.pumpAndSettle();

      await tapEvaluation(tester, '잘함');
      expect(find.byTooltip('정렬'), findsNothing);

      await tapEvaluation(tester, '물음표');
      expect(find.text('많이 쓴 순'), findsOneWidget);
      await tester.tap(find.byTooltip('정렬'));
      await tester.pumpAndSettle();
      expect(find.text('잘함 순'), findsOneWidget);
      expect(find.text('못함 순'), findsNothing);
      await tester.tap(find.text('많이 쓴 순').first, warnIfMissed: false);
      await tester.pumpAndSettle();

      await tapEvaluation(tester, '잘함');
      await tapEvaluation(tester, '물음표');
      expect(find.text('못함 순'), findsOneWidget);

      await closePage(tester);
    });

    testWidgets('기술·폼·상황 태그가 없으면 안내한다', (tester) async {
      final id = await addSession(DateTime(2026, 10, 3));
      await addMemo(id, '더위', tags: ['더위']);
      await pumpPage(tester);

      expect(find.text('달린 태그가 없어요.'), findsOneWidget);

      await closePage(tester);
    });
  });
}
