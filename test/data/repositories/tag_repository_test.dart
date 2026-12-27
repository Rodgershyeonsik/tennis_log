import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_log/data/db/app_database.dart';
import 'package:tennis_log/data/db/enums.dart';
import 'package:tennis_log/data/repositories/tag_repository.dart';
import 'package:tennis_log/domain/models/tag_draft.dart';
import 'package:tennis_log/domain/tagging/tag_dictionary.dart';

import '../../support/tag_category_ids.dart';

void main() {
  late AppDatabase db;
  late TagRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TagRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('loadDictionary', () {
    test('시드된 태그 전체를 표현·제외 단어와 함께 돌려준다', () async {
      final dictionary = await repo.loadDictionary();
      expect(dictionary.entries, hasLength(58));
    });

    test('표현의 confidence가 함께 들어온다', () async {
      final dictionary = await repo.loadDictionary();
      final forehand = dictionary.entries.firstWhere((e) => e.name == '포핸드');

      final byAlias = {for (final a in forehand.aliases) a.alias: a.confidence};
      expect(byAlias['포핸드'], AliasConfidence.sure);
      expect(byAlias['포로'], AliasConfidence.ambiguous);
    });

    test('제외 단어가 함께 들어온다', () async {
      final dictionary = await repo.loadDictionary();
      final serve = dictionary.entries.firstWhere((e) => e.name == '서브');

      expect(serve.exclusions, containsAll(['서브 리턴', '서브 리시브']));
    });

    test('제외 단어가 없는 태그는 빈 목록이다', () async {
      final dictionary = await repo.loadDictionary();
      final poaching = dictionary.entries.firstWhere((e) => e.name == '포칭');

      expect(poaching.exclusions, isEmpty);
    });

    test('부모 태그 id가 들어온다', () async {
      final dictionary = await repo.loadDictionary();
      final volley = dictionary.entries.firstWhere((e) => e.name == '발리');
      final backVolley = dictionary.entries.firstWhere((e) => e.name == '백발리');

      expect(backVolley.parentTagId, volley.tagId);
      expect(volley.parentTagId, isNull);
    });

    test('보관 처리된 태그는 제외한다', () async {
      // 자동으로 더 붙이고 싶지 않은 태그라 엔진에 넘기지 않는다.
      await (db.update(db.tags)..where((t) => t.name.equals('포칭'))).write(
        const TagsCompanion(isArchived: Value(true)),
      );

      final dictionary = await repo.loadDictionary();
      expect(dictionary.entries, hasLength(57));
      expect(dictionary.entries.map((e) => e.name), isNot(contains('포칭')));
    });
  });

  group('search (자동완성)', () {
    test('부분 일치로 찾는다', () async {
      final results = await repo.search('발리');
      expect(results.map((t) => t.name), containsAll(['발리', '포발리', '백발리']));
    });

    test('이름 순으로 정렬한다', () async {
      final results = await repo.search('발리');
      final names = results.map((t) => t.name).toList();
      expect(names, orderedEquals([...names]..sort()));
    });

    test('검색어가 비어 있으면 전체에서 limit만큼 돌려준다', () async {
      expect(await repo.search('  ', limit: 5), hasLength(5));
    });

    test('일치하는 태그가 없으면 빈 목록이다 (새 태그 만들기로 간다)', () async {
      expect(await repo.search('존재하지않는태그이름'), isEmpty);
    });

    test('보관 처리된 태그는 제외한다', () async {
      await (db.update(db.tags)..where((t) => t.name.equals('포칭'))).write(
        const TagsCompanion(isArchived: Value(true)),
      );

      expect(await repo.search('포칭'), isEmpty);
    });
  });

  Future<Tag> tagOf(String name) async => (await repo.findByName(name))!;

  Future<TagDraft> draftOf(String name) async =>
      (await repo.loadDraft((await tagOf(name)).id))!;

  const ambiguousDropShot = TagAlias(
    alias: '드롭샷',
    confidence: AliasConfidence.ambiguous,
  );

  group('findOrCreate', () {
    test('새 이름이면 만든다', () async {
      final tag = await repo.findOrCreate(
        name: '드롭샷',
        categoryId: await categoryIdOf(db, '기술'),
      );

      expect(tag.name, '드롭샷');
      expect(tag.categoryId, await categoryIdOf(db, '기술'));
      expect(await repo.findByName('드롭샷'), isNotNull);
    });

    test('앞뒤 공백을 제거한다', () async {
      final tag = await repo.findOrCreate(
        name: '  드롭샷  ',
        categoryId: await categoryIdOf(db, '기술'),
      );

      expect(tag.name, '드롭샷');
    });

    test('이미 있는 이름이면 그 태그를 돌려주고 새로 만들지 않는다', () async {
      final before = (await db.select(db.tags).get()).length;

      final tag = await repo.findOrCreate(
        name: '포칭',
        categoryId: await categoryIdOf(db, '폼'), // 다른 카테고리로 넣어도
      );

      expect(tag.categoryId, await categoryIdOf(db, '상황')); // 기존 값이 유지된다
      expect((await db.select(db.tags).get()).length, before);
    });

    test('영문 대소문자만 다른 이름이면 이미 있는 태그를 돌려준다', () async {
      final categoryId = await categoryIdOf(db, '상황');
      final existing = await repo.findOrCreate(
        name: 'T존',
        categoryId: categoryId,
      );

      final found = await repo.findOrCreate(name: 't존', categoryId: categoryId);

      expect(found, existing);
    });

    test('새로 만든 태그에는 이름이 추천 표현으로 들어간다', () async {
      await repo.findOrCreate(
        name: ' 드롭샷 ',
        categoryId: await categoryIdOf(db, '기술'),
      );

      expect((await draftOf('드롭샷')).aliases, [ambiguousDropShot]);
    });

    test('이미 있는 태그를 또 만들려고 해도, 지워 둔 인식 표현이 되살아나지 않는다', () async {
      final categoryId = await categoryIdOf(db, '기술');

      // 1. 드롭샷 태그를 만든다. 이름이 추천 표현으로 함께 들어간다.
      await repo.findOrCreate(name: '드롭샷', categoryId: categoryId);
      // 2. 태그 편집에서 그 표현을 지운다.
      final edited = (await draftOf('드롭샷')).copyWith(aliases: const []);
      await repo.save(edited);
      // 3. 다른 메모에서 드롭샷을 또 만들려고 한다.
      await repo.findOrCreate(name: '드롭샷', categoryId: categoryId);

      expect(await draftOf('드롭샷'), edited);
    });
  });

  group('save: 추가', () {
    test('이름의 앞뒤 공백을 빼고, 이름을 추천 표현으로 함께 넣는다', () async {
      final volley = await tagOf('발리');

      final result = await repo.save(
        TagDraft(
          name: ' 드롭샷 ',
          categoryId: volley.categoryId,
          parentTagId: volley.id,
          exclusions: const ['드롭샷 리턴'],
        ),
      );

      expect(result, TagSaveResult.saved);
      final saved = await draftOf('드롭샷');
      expect(saved.parentTagId, volley.id);
      expect(saved.aliases, [ambiguousDropShot]);
      expect(saved.exclusions, ['드롭샷 리턴']);
    });

    test('이름과 같은 표현을 직접 넣었으면 더 넣지 않는다', () async {
      const alias = TagAlias(alias: '드롭샷', confidence: AliasConfidence.sure);

      await repo.save(
        TagDraft(
          name: '드롭샷',
          categoryId: await categoryIdOf(db, '기술'),
          aliases: const [alias],
        ),
      );

      expect((await draftOf('드롭샷')).aliases, [alias]);
    });

    test('빈 이름과 이미 있는 이름은 저장하지 않는다', () async {
      final categoryId = await categoryIdOf(db, '기술');
      final before = (await db.select(db.tags).get()).length;

      expect(
        await repo.save(TagDraft(name: '  ', categoryId: categoryId)),
        TagSaveResult.emptyName,
      );
      expect(
        await repo.save(TagDraft(name: ' 리턴 ', categoryId: categoryId)),
        TagSaveResult.duplicateName,
      );
      expect((await db.select(db.tags).get()).length, before);
    });
  });

  group('save: 이름의 영문 대소문자', () {
    setUp(() async {
      await repo.save(
        TagDraft(name: 'T존', categoryId: await categoryIdOf(db, '상황')),
      );
    });

    test('대소문자만 다른 이름으로 추가하거나 바꿀 수 없다', () async {
      final serve = await draftOf('서브');

      expect(
        await repo.save(TagDraft(name: 't존', categoryId: serve.categoryId)),
        TagSaveResult.duplicateName,
      );
      expect(
        await repo.save(serve.copyWith(name: 't존')),
        TagSaveResult.duplicateName,
      );
    });

    test('자기 이름의 대소문자는 바꿀 수 있다', () async {
      final before = await draftOf('T존');

      expect(await repo.save(before.copyWith(name: 't존')), TagSaveResult.saved);
      expect((await repo.loadDraft(before.id!))!.name, 't존');
    });
  });

  group('save: 편집', () {
    test('이미 있는 이름으로 바꾸면 다른 변경도 저장하지 않는다', () async {
      final before = await draftOf('서브');

      final result = await repo.save(
        before.copyWith(name: '리턴', aliases: const []),
      );

      expect(result, TagSaveResult.duplicateName);
      expect(await draftOf('서브'), before);
    });

    test('자기 이름을 그대로 두고 표현과 제외 단어를 바꿀 수 있다', () async {
      final before = await draftOf('서브');
      final changed = before.copyWith(
        aliases: [
          ...before.aliases.where((a) => a.alias != '세컨'),
          const TagAlias(alias: '세컨', confidence: AliasConfidence.ambiguous),
        ],
        exclusions: const ['서브 리턴'],
      );

      expect(await repo.save(changed), TagSaveResult.saved);
      expect(await draftOf('서브'), changed);
    });

    test('서브의 표현과 제외 단어를 모두 지워도, 다른 태그의 것은 남아 있다', () async {
      Future<List<TagDictionaryEntry>> tagsExceptServe() async {
        final dictionary = await repo.loadDictionary();
        return dictionary.entries.where((e) => e.name != '서브').toList();
      }

      final before = await tagsExceptServe();
      final emptied = (await draftOf('서브'))
          .copyWith(aliases: const [], exclusions: const []);

      await repo.save(emptied);

      expect(await draftOf('서브'), emptied);
      expect(await tagsExceptServe(), before);
    });

    test('저장하다 실패하면 이름과 표현이 모두 저장 전으로 돌아온다', () async {
      final before = await draftOf('서브');
      // 같은 표현이 둘이면 DB가 거부한다. 기존 표현을 지운 다음에 실패한다.
      final broken = before.copyWith(
        name: '서비스',
        aliases: [...before.aliases, before.aliases.first],
      );

      await expectLater(repo.save(broken), throwsA(anything));

      expect(await repo.loadDraft(before.id!), before);
    });

    test('이름을 바꿔도 표현은 그대로다', () async {
      final before = await draftOf('서브');

      await repo.save(before.copyWith(name: '서비스'));

      expect(await draftOf('서비스'), before.copyWith(name: '서비스'));
    });

    test('공백이 의도된 표현을 그대로 둔다', () async {
      final before = await draftOf('수면');
      expect(before.aliases.map((a) => a.alias), contains('잠 '));

      await repo.save(before);

      expect(await draftOf('수면'), before);
    });
  });

  group('save: 위계와 이동', () {
    test('자식이 있는 태그의 분류를 바꾸면 자식도 함께 옮긴다', () async {
      final volley = await draftOf('발리');
      final form = await categoryIdOf(db, '폼');

      final result = await repo.save(volley.copyWith(categoryId: form));

      expect(result, TagSaveResult.saved);
      expect((await tagOf('발리')).categoryId, form);
      for (final name in ['포발리', '백발리']) {
        final child = await tagOf(name);
        expect(child.categoryId, form);
        expect(child.parentTagId, volley.id);
      }
    });

    test('자식만 다른 분류로 옮기면 부모와의 연결을 끊는다', () async {
      final form = await categoryIdOf(db, '폼');
      final sibling = await tagOf('포발리');

      final result = await repo.save(
        (await draftOf('백발리')).copyWith(categoryId: form),
      );

      expect(result, TagSaveResult.saved);
      final moved = await tagOf('백발리');
      expect(moved.categoryId, form);
      expect(moved.parentTagId, isNull);
      expect(await tagOf('포발리'), sibling);
    });

    test('분류와 부모를 함께 바꿀 수 있다', () async {
      final toss = await tagOf('토스');

      final result = await repo.save(
        (await draftOf('백발리'))
            .copyWith(categoryId: toss.categoryId, parentTagId: toss.id),
      );

      expect(result, TagSaveResult.saved);
      expect((await tagOf('백발리')).parentTagId, toss.id);
    });

    test('위계 규칙에 맞지 않는 부모는 저장하지 않는다', () async {
      Future<void> expectRejected(
        String name, {
        required String parent,
        required String rule,
      }) async {
        final before = await draftOf(name);
        final parentId = (await tagOf(parent)).id;
        expect(
          await repo.save(before.copyWith(parentTagId: parentId)),
          TagSaveResult.invalidParent,
          reason: rule,
        );
        expect(await draftOf(name), before);
      }

      await expectRejected('발리', parent: '서브', rule: '자식이 있는 태그는 부모를 가질 수 없다');
      await expectRejected('서브', parent: '서브', rule: '자신은 부모가 될 수 없다');
      await expectRejected('서브', parent: '백발리', rule: '부모가 있는 태그는 부모가 될 수 없다');
      await expectRejected('서브', parent: '토스', rule: '다른 분류의 태그는 부모가 될 수 없다');
    });
  });

  test('자식이 있는 태그를 지우면 자식과 메모는 남는다 (remove)', () async {
    final volley = await tagOf('발리');
    final child = await tagOf('백발리');
    final sessionId = await db
        .into(db.sessions)
        .insert(
          SessionsCompanion.insert(
            date: DateTime(2026, 9, 29),
            tagReviewed: const Value(true),
          ),
        );
    final memoId = await db
        .into(db.memos)
        .insert(
          MemosCompanion.insert(
            sessionId: sessionId,
            content: '발리',
            orderIndex: 0,
          ),
        );
    for (final tag in [volley, child]) {
      await db
          .into(db.memoTags)
          .insert(
            MemoTagsCompanion.insert(
              memoId: memoId,
              tagId: tag.id,
              source: MemoTagSource.auto,
              status: MemoTagStatus.confirmed,
            ),
          );
    }

    await repo.remove(volley.id);

    expect(await repo.findByName('발리'), isNull);
    expect((await tagOf('포발리')).parentTagId, isNull);
    expect((await tagOf('백발리')).parentTagId, isNull);
    expect((await db.select(db.memos).getSingle()).id, memoId);
    expect((await db.select(db.memoTags).getSingle()).tagId, child.id);
    expect((await db.select(db.sessions).getSingle()).tagReviewed, isTrue);

    final aliases = await db.select(db.tagAliases).get();
    expect(aliases.where((a) => a.tagId == volley.id), isEmpty);
  });
}
