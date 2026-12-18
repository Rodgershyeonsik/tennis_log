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
import 'package:tennis_log/ui/search/search_filter_labels.dart';
import 'package:tennis_log/ui/search/search_notifier.dart';
import 'package:tennis_log/ui/search/search_page.dart';
import 'package:tennis_log/ui/search/widgets/memo_result_card.dart';

/// 조회 화면의 메모 탭과 필터 시트.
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
    SessionType type = SessionType.game,
  }) {
    return db
        .into(db.sessions)
        .insert(
          SessionsCompanion.insert(
            date: date,
            sessionType: Value(type),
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
  }

  /// 필터 버튼과 요약 막대는 시트에 가려져도 트리에 남으므로, 버튼은 아이콘으로 찾는다.
  Finder filterButton(String label) {
    return find.ancestor(
      of: find.byIcon(Icons.tune),
      matching: find.widgetWithText(FilterChip, label),
    );
  }

  Future<void> openFilterSheet(WidgetTester tester) async {
    await tester.tap(
      find.ancestor(
        of: find.byIcon(Icons.tune),
        matching: find.byType(FilterChip),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    // 고른 조건의 이름은 시트 아래쪽에도 나오므로, 먼저 나오는 칩을 누른다.
    final target = find
        .descendant(
          of: find.byType(BottomSheet).last,
          matching: find.text(text),
        )
        .first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  /// 평가 토글. 메모 카드의 평가 아이콘에도 같은 툴팁이 있어서 버튼으로 찾는다.
  Finder evaluationToggle(String label) {
    return find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == label,
    );
  }

  Future<void> tapEvaluation(WidgetTester tester, String label) async {
    await tester.tap(evaluationToggle(label));
    await tester.pumpAndSettle();
  }

  Future<int> addPlace(String name) {
    final now = DateTime(2026, 10, 1);
    return db
        .into(db.places)
        .insert(
          PlacesCompanion.insert(
            name: name,
            surface: SurfaceType.clay,
            isIndoor: false,
            createdAt: Value(now),
            lastUsedAt: Value(now),
          ),
        );
  }

  Finder memoTab(int count) => find.widgetWithText(Tab, '메모 $count');

  Finder inCard(IconData icon) {
    return find.descendant(
      of: find.byType(MemoResultCard),
      matching: find.byIcon(icon),
    );
  }

  /// 시트 맨 아래 줄의 결과 수.
  Finder resultCount({required int sessions, required int memos}) {
    return find.text('조회 결과 · 세션 $sessions개 · 메모 $memos개', findRichText: true);
  }

  bool isSelected(WidgetTester tester, String label) {
    return tester
        .widget<RawChip>(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.widgetWithText(RawChip, label),
          ),
        )
        .selected;
  }

  /// 시트 바깥(화면 맨 위)을 눌러 닫는다.
  Future<void> dismissSheet(WidgetTester tester) async {
    await tester.tapAt(const Offset(200, 10));
    await tester.pumpAndSettle();
  }

  testWidgets('메모 카드는 날짜, 장소, 본문 전체, 태그를 보여준다', (tester) async {
    final longMemo = '서브 토스가 흔들렸다. ' * 30;
    final session = await addSession(DateTime(2026, 10, 13), place: '귀뚜라미 실내');
    await addMemo(
      session,
      longMemo,
      evaluation: MemoEvaluation.bad,
      tags: ['서브'],
    );
    await pumpPage(tester);

    expect(memoTab(1), findsOneWidget);
    expect(find.text('26/10/13 화 · 귀뚜라미 실내'), findsOneWidget);
    final body = tester.widget<Text>(find.text(longMemo));
    expect(body.maxLines, isNull);
    expect(inCard(Icons.thumb_down), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('평가가 없음이면 카드에 평가 아이콘을 두지 않는다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    await addMemo(session, '그냥 메모');
    await pumpPage(tester);

    expect(find.text('그냥 메모'), findsOneWidget);
    expect(inCard(Icons.remove_circle), findsNothing);

    await closePage(tester);
  });

  testWidgets('조회 대상이 아닌 일지 수를 안내하고, 없으면 숨긴다', (tester) async {
    final draft = await addSession(
      DateTime(2026, 10, 13),
      status: SessionStatus.draft,
      tagReviewed: false,
    );
    await addMemo(draft, '작성 중');
    await pumpPage(tester);

    expect(find.text('확인 완료 전 일지 1개는 빠졌어요'), findsOneWidget);

    await tester.runAsync(() async {
      await (db.delete(db.sessions)..where((t) => t.id.equals(draft))).go();
    });
    await tester.pumpAndSettle();

    expect(find.textContaining('빠졌어요'), findsNothing);

    await closePage(tester);
  });

  testWidgets('정렬을 바꾸면 세션 순서만 뒤집히고 세션 안은 쓴 순서다', (tester) async {
    final older = await addSession(DateTime(2026, 10, 12));
    final newer = await addSession(DateTime(2026, 10, 13));
    await addMemo(older, 'X-0');
    await addMemo(older, 'X-1', orderIndex: 1);
    await addMemo(newer, 'Y-0');
    await pumpPage(tester);

    double top(String text) => tester.getTopLeft(find.text(text)).dy;

    expect(top('Y-0'), lessThan(top('X-0')));
    expect(top('X-0'), lessThan(top('X-1')));

    await tester.tap(find.text('최신순'));
    await tester.pumpAndSettle();

    expect(find.text('오래된순'), findsOneWidget);
    expect(top('X-0'), lessThan(top('X-1')));
    expect(top('X-1'), lessThan(top('Y-0')));

    await closePage(tester);
  });

  testWidgets('요약 칩은 결과 안에서 좁혀 보고 건수와 필터는 바꾸지 않는다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    await addMemo(session, '서브 메모', tags: ['서브']);
    await addMemo(session, '리턴 메모', orderIndex: 1, tags: ['리턴']);
    await addMemo(session, '발리 메모', orderIndex: 2, tags: ['발리']);
    await pumpPage(tester);
    await tester.tap(find.text('태그 요약'));
    await tester.pumpAndSettle();

    FilterChip chip(String label) {
      return tester.widget<FilterChip>(
        find.ancestor(of: find.text(label), matching: find.byType(FilterChip)),
      );
    }

    await tester.tap(find.text('리턴 1 ·'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(Tab, '메모 1 / 3'), findsOneWidget);
    expect(find.text('리턴 메모'), findsOneWidget);
    expect(find.text('서브 메모'), findsNothing);
    expect(chip('리턴 1 ·').selected, isTrue);
    expect(find.text('서브 1 ·'), findsOneWidget);
    expect(find.text('필터'), findsOneWidget);
    expect(filterButton('필터'), findsOneWidget);

    await tester.tap(find.text('서브 1 ·'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(Tab, '메모 2 / 3'), findsOneWidget);
    expect(find.text('서브 메모'), findsOneWidget);
    expect(find.text('발리 메모'), findsNothing);

    await tester.tap(find.text('리턴 1 ·'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('서브 1 ·'));
    await tester.pumpAndSettle();

    expect(memoTab(3), findsOneWidget);
    expect(find.text('발리 메모'), findsOneWidget);

    await closePage(tester);
  });

  group('결과가 바뀌어도 좁혀 보기를 유지한다', () {
    /// 못한 서브, 잘한 리턴, 못한 발리를 쓰고 요약 칩 [tags]를 켠다.
    Future<void> narrow(WidgetTester tester, List<String> tags) async {
      final session = await addSession(DateTime(2026, 10, 13));
      await addMemo(
        session,
        '못한 서브',
        evaluation: MemoEvaluation.bad,
        tags: ['서브'],
      );
      await addMemo(
        session,
        '잘한 리턴',
        orderIndex: 1,
        evaluation: MemoEvaluation.good,
        tags: ['리턴'],
      );
      await addMemo(
        session,
        '못한 발리',
        orderIndex: 2,
        evaluation: MemoEvaluation.bad,
        tags: ['발리'],
      );
      await pumpPage(tester);
      await tester.tap(find.text('태그 요약'));
      await tester.pumpAndSettle();
      for (final tag in tags) {
        await tester.tap(find.text('$tag 1 ·'));
        await tester.pumpAndSettle();
      }
    }

    bool chipSelected(WidgetTester tester, String tag) {
      return tester
          .widget<FilterChip>(
            find.ancestor(
              of: find.text('$tag 1 ·'),
              matching: find.byType(FilterChip),
            ),
          )
          .selected;
    }

    testWidgets('칩이 남은 태그는 켜 두고 없어진 태그만 뺀다', (tester) async {
      await narrow(tester, ['서브', '리턴']);
      expect(find.widgetWithText(Tab, '메모 2 / 3'), findsOneWidget);

      await tapEvaluation(tester, '못함');

      expect(find.widgetWithText(Tab, '메모 1 / 2'), findsOneWidget);
      expect(chipSelected(tester, '서브'), isTrue);

      await tapEvaluation(tester, '못함');

      expect(find.widgetWithText(Tab, '메모 1 / 3'), findsOneWidget);
      expect(chipSelected(tester, '리턴'), isFalse);

      await closePage(tester);
    });

    testWidgets('칩이 다 없어지면 풀리고 되돌려도 꺼져 있다', (tester) async {
      await narrow(tester, ['서브']);

      await tapEvaluation(tester, '잘함');
      expect(memoTab(1), findsOneWidget);
      expect(find.text('잘한 리턴'), findsOneWidget);

      await tapEvaluation(tester, '잘함');
      expect(memoTab(3), findsOneWidget);
      expect(chipSelected(tester, '서브'), isFalse);

      await closePage(tester);
    });

    testWidgets('세션 조건을 바꿔도 남는다', (tester) async {
      await narrow(tester, ['서브']);
      await openFilterSheet(tester);
      await tapText(tester, '게임');
      await dismissSheet(tester);

      expect(find.widgetWithText(Tab, '메모 1 / 3'), findsOneWidget);
      expect(chipSelected(tester, '서브'), isTrue);

      await closePage(tester);
    });

    testWidgets('일지를 고치는 동안 칩이 없어져도 다시 나타나면 켜져 있다', (tester) async {
      final other = await addSession(DateTime(2026, 10, 14));
      await addMemo(other, '다른 일지 메모', tags: ['스매시']);
      await narrow(tester, ['서브']);
      // 조건을 한 번 바꾼 뒤에도, 그다음 일지 수정은 조건 변경으로 보지 않는다.
      await tapEvaluation(tester, '못함');
      await tapEvaluation(tester, '못함');
      expect(find.widgetWithText(Tab, '메모 1 / 4'), findsOneWidget);

      Future<void> setReviewed(bool value) async {
        await (db.update(db.sessions)..where((t) => t.id.isNotValue(other)))
            .write(SessionsCompanion(tagReviewed: Value(value)));
        await tester.pumpAndSettle();
      }

      await setReviewed(false);
      expect(memoTab(1), findsOneWidget);
      expect(find.text('다른 일지 메모'), findsOneWidget);

      await setReviewed(true);
      expect(find.widgetWithText(Tab, '메모 1 / 4'), findsOneWidget);
      expect(chipSelected(tester, '서브'), isTrue);

      await closePage(tester);
    });

    testWidgets('접은 요약 카드의 머리에 좁혀 보는 태그를 쓴다', (tester) async {
      await narrow(tester, ['서브', '리턴']);
      expect(find.text('#리턴  #서브'), findsNothing);

      await tester.tap(find.text('태그 요약'));
      await tester.pumpAndSettle();

      expect(find.text('#리턴  #서브'), findsOneWidget);

      await closePage(tester);
    });
  });

  testWidgets('평가 토글은 여러 개 켜면 OR이고 터치 영역이 48dp다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    for (final (index, value) in MemoEvaluation.values.indexed) {
      await addMemo(session, value.name, orderIndex: index, evaluation: value);
    }
    await pumpPage(tester);

    await tapEvaluation(tester, '못함');
    expect(memoTab(1), findsOneWidget);
    await tapEvaluation(tester, '평가 없음');
    expect(memoTab(2), findsOneWidget);
    expect(find.text('bad'), findsOneWidget);
    expect(find.text('none'), findsOneWidget);
    // 평가는 필터 버튼의 수에 넣지 않는다.
    expect(filterButton('필터'), findsOneWidget);

    for (final label in ['잘함', '못함', '물음표', '평가 없음']) {
      final size = tester.getSize(evaluationToggle(label));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }

    await closePage(tester);
  });

  testWidgets('필터를 걸면 요약 칩도 결과 메모만 센다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    await addMemo(
      session,
      '못한 서브',
      evaluation: MemoEvaluation.bad,
      tags: ['서브'],
    );
    await addMemo(
      session,
      '잘한 서브',
      orderIndex: 1,
      evaluation: MemoEvaluation.good,
      tags: ['서브'],
    );
    await addMemo(
      session,
      '잘한 리턴',
      orderIndex: 2,
      evaluation: MemoEvaluation.good,
      tags: ['리턴'],
    );
    await pumpPage(tester);

    await tapEvaluation(tester, '못함');
    await tester.tap(find.text('태그 요약'));
    await tester.pumpAndSettle();

    expect(find.text('서브 1 ·'), findsOneWidget);
    expect(find.textContaining('리턴'), findsNothing);

    await closePage(tester);
  });

  testWidgets('정렬이 요약 카드 위에 놓인다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    await addMemo(session, '서브 메모', tags: ['서브']);
    await pumpPage(tester);

    expect(
      tester.getTopLeft(find.text('최신순')).dy,
      lessThan(tester.getTopLeft(find.text('태그 요약')).dy),
    );

    await closePage(tester);
  });

  testWidgets('요약 카드는 접혀 있다가 눌러서 펼치고 접는다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    await addMemo(session, '서브 메모', tags: ['서브']);
    await pumpPage(tester);

    expect(find.text('서브 1 ·'), findsNothing);

    await tester.tap(find.text('태그 요약'));
    await tester.pumpAndSettle();
    expect(find.text('서브 1 ·'), findsOneWidget);

    await tester.tap(find.text('태그 요약'));
    await tester.pumpAndSettle();
    expect(find.text('서브 1 ·'), findsNothing);

    await closePage(tester);
  });

  testWidgets('메모를 스크롤해도 요약 카드와 정렬은 그 자리에 있다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    for (var i = 0; i < 20; i++) {
      await addMemo(session, '메모 $i', orderIndex: i, tags: ['서브']);
    }
    await pumpPage(tester);

    final summaryTop = tester.getTopLeft(find.text('태그 요약')).dy;
    final sortTop = tester.getTopLeft(find.text('최신순')).dy;

    await tester.drag(find.text('메모 2'), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(find.text('메모 0'), findsNothing);
    expect(tester.getTopLeft(find.text('태그 요약')).dy, summaryTop);
    expect(tester.getTopLeft(find.text('최신순')).dy, sortTop);

    await closePage(tester);
  });

  testWidgets('목록은 조건이 바뀌면 맨 위에서 시작하고 탭을 다녀오면 그대로다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    for (var i = 0; i < 40; i++) {
      await addMemo(
        session,
        '메모 $i',
        orderIndex: i,
        evaluation: i.isEven ? MemoEvaluation.bad : MemoEvaluation.good,
        tags: ['서브'],
      );
    }
    await pumpPage(tester);

    double offset() => tester
        .state<ScrollableState>(
          find
              .ancestor(
                of: find.byType(MemoResultCard).first,
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;
    Future<void> scrollDown() async {
      await tester.drag(
        find.byType(MemoResultCard).at(2),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(offset(), greaterThan(0));
    }

    await scrollDown();
    final before = offset();
    await tester.tap(find.text('태그 통계'));
    await tester.pumpAndSettle();
    await tester.tap(memoTab(40));
    await tester.pumpAndSettle();
    expect(offset(), before);
    await tester.tap(find.text('태그 요약'));
    await tester.pumpAndSettle();
    expect(offset(), before);

    await tapEvaluation(tester, '못함');
    expect(offset(), 0);

    // 전에 내려 둔 조건으로 되돌아와도 맨 위다.
    await tapEvaluation(tester, '못함');
    expect(offset(), 0);

    await scrollDown();
    await tester.tap(find.text('서브 40 ·'));
    await tester.pumpAndSettle();
    expect(offset(), 0);

    await scrollDown();
    await tester.tap(find.text('최신순'));
    await tester.pumpAndSettle();
    expect(offset(), 0);

    await closePage(tester);
  });

  testWidgets('태그가 많아도 펼친 요약 카드가 메모 자리를 남긴다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    final names = (await tester.runAsync(() => db.select(db.tags).get()))!
        .map((tag) => tag.name)
        .toList();
    await addMemo(session, '태그 많은 메모', tags: names);
    await pumpPage(tester);

    await tester.tap(find.text('태그 요약'));
    await tester.pumpAndSettle();

    final sortTop = tester.getTopLeft(find.text('최신순')).dy;
    expect(sortTop, lessThan(500));
    expect(tester.takeException(), isNull);

    await closePage(tester);
  });

  testWidgets('시트를 위로 끌면 전체 높이까지 펼쳐진다', (tester) async {
    await pumpPage(tester);
    await openFilterSheet(tester);

    double sheetTop() => tester.getTopLeft(find.byType(BottomSheet)).dy;
    final initialTop = sheetTop();
    expect(initialTop, greaterThan(100));

    await tester.drag(find.text('코트 표면'), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(sheetTop(), 0);

    await closePage(tester);
  });

  testWidgets('조건이 없으면 요약 막대가 없고 버튼은 선택되지 않은 모양이다', (tester) async {
    await addMemo(await addSession(DateTime(2026, 10, 13)), '메모');
    await pumpPage(tester);

    expect(filterButton('필터'), findsOneWidget);
    expect(tester.widget<FilterChip>(filterButton('필터')).selected, isFalse);
    expect(find.text('필터 초기화'), findsNothing);

    await closePage(tester);
  });

  testWidgets('고르는 즉시 적용되고 바깥을 눌러 닫아도 남는다', (tester) async {
    final game = await addSession(DateTime(2026, 10, 12));
    await addMemo(game, '게임 메모');
    final lesson = await addSession(
      DateTime(2026, 10, 13),
      type: SessionType.lesson,
    );
    await addMemo(lesson, '레슨 메모');
    await addMemo(lesson, '레슨 메모 둘', orderIndex: 1);
    await pumpPage(tester);

    await openFilterSheet(tester);
    expect(resultCount(sessions: 2, memos: 3), findsOneWidget);

    await tapText(tester, '레슨');

    expect(resultCount(sessions: 1, memos: 2), findsOneWidget);
    expect(memoTab(2), findsOneWidget);

    await dismissSheet(tester);

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('게임 메모'), findsNothing);
    expect(tester.widget<FilterChip>(filterButton('필터 1')).selected, isTrue);
    expect(find.text(summaryText('레슨')), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('시트의 메모 수만 평가를 적용하고 세션 수는 줄지 않는다', (tester) async {
    final first = await addSession(DateTime(2026, 10, 12));
    await addMemo(first, '못한 메모', evaluation: MemoEvaluation.bad);
    final second = await addSession(DateTime(2026, 10, 13));
    await addMemo(second, '잘한 메모', evaluation: MemoEvaluation.good);
    await pumpPage(tester);
    await tapEvaluation(tester, '못함');

    await openFilterSheet(tester);

    expect(resultCount(sessions: 2, memos: 1), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('유형을 고르면 모든 세션이 꺼지고 다 끄면 다시 켜진다', (tester) async {
    await pumpPage(tester);
    await openFilterSheet(tester);
    expect(isSelected(tester, '모든 세션'), isTrue);

    await tapText(tester, '게임');
    await tapText(tester, '레슨');
    expect(isSelected(tester, '모든 세션'), isFalse);

    await tapText(tester, '모든 세션');
    expect(isSelected(tester, '모든 세션'), isTrue);
    expect(isSelected(tester, '게임'), isFalse);
    expect(isSelected(tester, '레슨'), isFalse);

    await tapText(tester, '게임');
    await tapText(tester, '게임');
    expect(isSelected(tester, '모든 세션'), isTrue);

    await closePage(tester);
  });

  testWidgets('고른 기간이나 최근 N세션을 다시 누르면 전체로 돌아간다', (tester) async {
    await pumpPage(tester);
    await openFilterSheet(tester);

    for (final kind in ['기간', '최근 N세션']) {
      await tapText(tester, kind);
      expect(isSelected(tester, '전체'), isFalse);

      await tapText(tester, kind);
      expect(isSelected(tester, '전체'), isTrue);
      expect(isSelected(tester, kind), isFalse);
    }

    await tapText(tester, '전체');
    expect(isSelected(tester, '전체'), isTrue);

    await closePage(tester);
  });

  testWidgets('시트 아래쪽에 적용한 필터를 나열하고 기본값도 쓴다', (tester) async {
    await pumpPage(tester);
    await openFilterSheet(tester);
    final summary = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(summaryText('최근 10세션 · 랠리 / 연습')),
    );

    await tapText(tester, '최근 N세션');
    await tapText(tester, '랠리 / 연습');
    expect(summary, findsOneWidget);

    await tapText(tester, '필터 초기화');
    expect(summary, findsNothing);
    expect(find.text(summaryText('전체 기간 · 모든 세션')), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('시트의 칩에 체크 표시가 없다', (tester) async {
    await pumpPage(tester);
    await openFilterSheet(tester);

    final chips = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(RawChip),
    );
    for (final element in chips.evaluate()) {
      final chip = element.widget as RawChip;
      expect(
        chip.showCheckmark ?? ChipTheme.of(element).showCheckmark,
        isFalse,
      );
    }

    await closePage(tester);
  });

  testWidgets('최근 N세션의 N은 시트를 닫고 범위를 바꿨다 돌아와도 남는다', (tester) async {
    for (var day = 1; day <= 9; day++) {
      await addMemo(await addSession(DateTime(2026, 10, day)), '메모 $day');
    }
    await pumpPage(tester);
    await openFilterSheet(tester);
    await tapText(tester, '최근 N세션');
    expect(find.text('10세션'), findsOneWidget);

    // 화면을 다시 그리지 않고 연달아 눌러도 빠지지 않는다.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('세션 수 줄이기'));
    }
    await tester.pumpAndSettle();
    expect(find.text('7세션'), findsOneWidget);
    expect(resultCount(sessions: 7, memos: 7), findsOneWidget);

    await tapText(tester, '기간');
    await tester.tap(find.widgetWithText(TextButton, '닫기'));
    await tester.pumpAndSettle();
    expect(find.text(summaryText('최근 1개월')), findsOneWidget);

    await openFilterSheet(tester);
    await tapText(tester, '최근 N세션');

    expect(find.text('7세션'), findsOneWidget);
    expect(find.text(summaryText('최근 7세션')), findsOneWidget);
    expect(find.text(summaryText('최근 7세션 · 모든 세션')), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('요약 막대의 글을 누르면 시트가 열리고 초기화하면 평가만 남는다', (tester) async {
    final session = await addSession(DateTime(2026, 10, 13));
    await addMemo(session, '못한 메모', evaluation: MemoEvaluation.bad);
    await addMemo(session, '그냥 메모', orderIndex: 1);
    await pumpPage(tester);
    await tapEvaluation(tester, '못함');
    await openFilterSheet(tester);
    await tapText(tester, '레슨');
    await tapText(tester, '클레이');
    await dismissSheet(tester);
    expect(find.text('조건에 맞는 메모가 없어요.'), findsOneWidget);

    await tester.tap(find.text(summaryText('레슨 · 클레이')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);

    await tapText(tester, '필터 초기화');

    expect(isSelected(tester, '모든 세션'), isTrue);
    expect(isSelected(tester, '클레이'), isFalse);
    expect(filterButton('필터'), findsOneWidget);
    expect(find.text(summaryText('레슨 · 클레이')), findsNothing);
    expect(memoTab(1), findsOneWidget);

    await closePage(tester);
  });

  testWidgets('장소를 고르면 버튼에 이름이 나오고 표면과 실내·야외를 비우고 끈다', (tester) async {
    final first = await addPlace('남산 코트');
    await addPlace('귀뚜라미 실내');
    final session = await addSession(DateTime(2026, 10, 13));
    await (db.update(db.sessions)..where((t) => t.id.equals(session))).write(
      SessionsCompanion(placeId: Value(first)),
    );
    await addMemo(session, '장소 메모');
    await pumpPage(tester);
    await openFilterSheet(tester);

    FilterChip chip(String label) {
      return tester.widget<FilterChip>(find.widgetWithText(FilterChip, label));
    }

    double placeWidth(String label) {
      return tester.getSize(find.widgetWithText(FilterChip, label)).width;
    }

    await tapText(tester, '클레이');
    expect(chip('클레이').selected, isTrue);

    await tapText(tester, '장소 선택');
    await tester.tap(find.widgetWithText(ListTile, '남산 코트'));
    await tester.pumpAndSettle();
    expect(resultCount(sessions: 1, memos: 1), findsOneWidget);
    final oneName = placeWidth('남산 코트');

    await tester.tap(find.widgetWithText(ListTile, '귀뚜라미 실내'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '닫기').last);
    await tester.pumpAndSettle();

    expect(chip('남산 코트, 귀뚜라미 실내').selected, isTrue);
    expect(placeWidth('남산 코트, 귀뚜라미 실내'), greaterThan(oneName));
    expect(find.text(summaryText('남산 코트 · 귀뚜라미 실내')), findsOneWidget);
    expect(
      find.text(summaryText('전체 기간 · 모든 세션 · 남산 코트 · 귀뚜라미 실내')),
      findsOneWidget,
    );
    expect(chip('클레이').selected, isFalse);
    expect(chip('클레이').onSelected, isNull);
    expect(chip('실내').onSelected, isNull);
    expect(find.text('특정 장소를 고르면 선택할 수 없어요'), findsNWidgets(2));

    await tapText(tester, '남산 코트, 귀뚜라미 실내');
    await tester.tap(find.text('모두 해제'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.text('모두 해제'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, '닫기').last);
    await tester.pumpAndSettle();

    expect(find.text('장소 선택'), findsOneWidget);
    expect(chip('클레이').onSelected, isNotNull);

    await closePage(tester);
  });

  testWidgets('요약 막대는 두 줄이 되어도 위아래 여백이 같다', (tester) async {
    await pumpPage(tester);
    final notifier = ProviderScope.containerOf(
      tester.element(find.byType(SearchPage)),
    ).read(searchProvider.notifier);

    Future<(double, double)> paddingOf(String plain) async {
      final text = summaryText(plain);
      await tester.pumpAndSettle();
      final bar = tester.getRect(
        find.ancestor(of: find.text(text), matching: find.byType(Card)),
      );
      final label = tester.getRect(find.text(text));
      return (label.top - bar.top, label.height);
    }

    notifier.setSessionTypes({SessionType.game});
    final (oneLinePadding, oneLineHeight) = await paddingOf('게임');
    notifier.setSessionTypes(SessionType.values.toSet());
    notifier.setSurfaces(SurfaceType.values.toSet());
    final (twoLinePadding, twoLineHeight) = await paddingOf(
      '게임 · 레슨 · 랠리 / 연습 · 하드 · 인조잔디 · 클레이 · 기타',
    );

    expect(twoLineHeight, greaterThan(oneLineHeight));
    expect(twoLinePadding, oneLinePadding);

    await closePage(tester);
  });

  testWidgets('장소 이름이 길면 버튼은 시트 폭까지만 늘어난다', (tester) async {
    for (var i = 0; i < 4; i++) {
      await addPlace('이름이 아주 긴 테니스 코트 $i');
    }
    await pumpPage(tester);
    await openFilterSheet(tester);
    await tester.dragUntilVisible(
      find.text('장소 선택'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tapText(tester, '장소 선택');
    for (var i = 0; i < 4; i++) {
      final row = find.widgetWithText(ListTile, '이름이 아주 긴 테니스 코트 $i');
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.widgetWithText(TextButton, '닫기').last);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final chip = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.widgetWithText(
        FilterChip,
        [for (var i = 0; i < 4; i++) '이름이 아주 긴 테니스 코트 $i'].join(', '),
      ),
    );
    expect(tester.getSize(chip).width, lessThanOrEqualTo(368));

    await closePage(tester);
  });

  group('결과가 없을 때', () {
    /// 요약 막대에도 `필터 초기화`가 있어서 탭 안에서만 찾는다.
    Finder inTab(String text) {
      return find.descendant(
        of: find.byType(TabBarView),
        matching: find.text(text),
      );
    }

    testWidgets('조건이 없으면 문구만 보여준다', (tester) async {
      await pumpPage(tester);

      expect(find.text('조건에 맞는 메모가 없어요.'), findsOneWidget);
      expect(inTab('평가 선택 해제'), findsNothing);
      expect(inTab('필터 초기화'), findsNothing);
      expect(evaluationToggle('못함'), findsOneWidget);
      expect(find.text('최신순'), findsNothing);

      await closePage(tester);
    });

    testWidgets('걸린 조건마다 푸는 버튼이 나오고 바로 적용한다', (tester) async {
      final session = await addSession(DateTime(2026, 10, 13));
      await addMemo(session, '게임 메모');
      await pumpPage(tester);
      await openFilterSheet(tester);
      await tapText(tester, '레슨');
      await dismissSheet(tester);
      expect(inTab('평가 선택 해제'), findsNothing);
      expect(inTab('필터 초기화'), findsOneWidget);

      await tapEvaluation(tester, '못함');
      expect(inTab('평가 선택 해제'), findsOneWidget);

      await tester.tap(inTab('필터 초기화'));
      await tester.pumpAndSettle();
      expect(inTab('필터 초기화'), findsNothing);
      expect(filterButton('필터'), findsOneWidget);

      await tester.tap(inTab('평가 선택 해제'));
      await tester.pumpAndSettle();
      expect(find.text('게임 메모'), findsOneWidget);

      await closePage(tester);
    });
  });
}

/// 요약 막대·필터 시트 아래쪽에 실제로 그려지는 글. `a · b`로 쓴 표기를 화면과 같은 방식으로 잇는다.
String summaryText(String plain) => joinFilterLabels(plain.split(' · '));
