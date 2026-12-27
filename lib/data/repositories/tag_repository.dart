import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../db/app_database.dart';
import '../db/database_provider.dart';
import '../db/enums.dart';
import '../../domain/models/tag_draft.dart';
import '../../domain/tagging/tag_dictionary.dart';

part 'tag_repository.g.dart';

/// 태그 사전 읽기·쓰기. 메모-태그 연결은 [MemoRepository]가 담당한다.
class TagRepository {
  TagRepository(this._db);

  final AppDatabase _db;

  /// 자동 태그 엔진(3단계)에 넘길 사전 전체.
  ///
  /// 태그 58개 + 표현 180여 개 규모라 한 번에 읽어서 메모리에 올린다.
  /// 보관 처리된(isArchived) 태그는 더 이상 자동으로 붙이지 않으므로 제외한다.
  Future<TagDictionary> loadDictionary() async {
    final tags = await (_db.select(
      _db.tags,
    )..where((t) => t.isArchived.equals(false))).get();

    final aliases = await _db.select(_db.tagAliases).get();
    final exclusions = await _db.select(_db.tagExclusions).get();

    final aliasesByTag = <int, List<TagAlias>>{};
    for (final row in aliases) {
      aliasesByTag
          .putIfAbsent(row.tagId, () => [])
          .add(TagAlias(alias: row.alias, confidence: row.confidence));
    }

    final exclusionsByTag = <int, List<String>>{};
    for (final row in exclusions) {
      exclusionsByTag.putIfAbsent(row.tagId, () => []).add(row.word);
    }

    return TagDictionary(
      entries: [
        for (final tag in tags)
          TagDictionaryEntry(
            tagId: tag.id,
            name: tag.name,
            parentTagId: tag.parentTagId,
            aliases: aliasesByTag[tag.id] ?? const [],
            exclusions: exclusionsByTag[tag.id] ?? const [],
          ),
      ],
    );
  }

  /// 태그 추가 시트의 자동완성. 부분 일치, 이름 순.
  Future<List<Tag>> search(String query, {int limit = 20}) {
    final trimmed = query.trim();
    final select = _db.select(_db.tags)
      ..where((t) => t.isArchived.equals(false));

    if (trimmed.isNotEmpty) {
      select.where((t) => t.name.like('%$trimmed%'));
    }

    select
      ..orderBy([(t) => OrderingTerm.asc(t.name)])
      ..limit(limit);
    return select.get();
  }

  /// 영문 대소문자는 구분하지 않는다. `T존`이 있으면 `t존`으로도 찾는다.
  Future<Tag?> findByName(String name) {
    return (_db.select(_db.tags)
          ..where((t) => t.name.collate(Collate.noCase).equals(name.trim()))
          ..limit(1))
        .getSingleOrNull();
  }

  /// "'입력값' 새 태그 만들기". 이름이 유일해야 하므로, 같은 이름이 이미 있으면
  /// 새로 만들지 않고 그 태그를 돌려준다.
  Future<Tag> findOrCreate({required String name, required int categoryId}) {
    return _db.transaction(() async {
      final existing = await findByName(name);
      if (existing != null) return existing;
      return _insert(TagDraft(name: name.trim(), categoryId: categoryId));
    });
  }

  /// 편집 화면을 채울 값. 태그가 없으면 null이다.
  Future<TagDraft?> loadDraft(int tagId) async {
    final tag = await _findById(tagId);
    if (tag == null) return null;

    final aliases =
        await (_db.select(_db.tagAliases)
              ..where((t) => t.tagId.equals(tagId))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    final exclusions =
        await (_db.select(_db.tagExclusions)
              ..where((t) => t.tagId.equals(tagId))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();

    return TagDraft(
      id: tag.id,
      name: tag.name,
      categoryId: tag.categoryId,
      parentTagId: tag.parentTagId,
      aliases: [
        for (final row in aliases)
          TagAlias(alias: row.alias, confidence: row.confidence),
      ],
      exclusions: [for (final row in exclusions) row.word],
    );
  }

  /// 태그를 추가하거나 고친다. 전부 저장되거나 전부 저장되지 않는다.
  ///
  /// 분류를 바꾸면 자식도 함께 옮기고, 원래 부모와의 연결은 끊는다.
  /// 표현과 제외 단어는 [draft]의 목록으로 통째로 바꾼다. 목록에 없는 것은 지워지므로,
  /// 편집은 [loadDraft]로 읽은 값에서 시작해야 한다. `'잠 '`처럼 공백이 의도된 표현이
  /// 있어서 다듬지 않고 받은 그대로 저장한다.
  Future<TagSaveResult> save(TagDraft draft) {
    return _db.transaction(() async {
      final name = draft.name.trim();
      if (name.isEmpty) return TagSaveResult.emptyName;

      final sameName = await findByName(name);
      if (sameName != null && sameName.id != draft.id) {
        return TagSaveResult.duplicateName;
      }

      var next = draft.copyWith(name: name);
      final id = draft.id;
      if (id == null) {
        if (!await _canHaveParent(next)) return TagSaveResult.invalidParent;
        await _insert(next);
        return TagSaveResult.saved;
      }

      final current = await _findById(id);
      if (current == null) throw StateError('없는 태그: $id');

      final isMoved = current.categoryId != next.categoryId;
      if (isMoved && next.parentTagId == current.parentTagId) {
        next = next.copyWith(parentTagId: null);
      }
      if (!await _canHaveParent(next)) return TagSaveResult.invalidParent;

      await _update(id, next);
      return TagSaveResult.saved;
    });
  }

  /// 태그를 지운다. 자식은 부모 없는 태그로 남고, 인식 표현·제외 단어·메모 연결은
  /// cascade로 함께 지워진다.
  Future<void> remove(int tagId) async {
    await _db.transaction(() async {
      await (_db.update(_db.tags)..where((t) => t.parentTagId.equals(tagId)))
          .write(const TagsCompanion(parentTagId: Value(null)));
      await (_db.delete(_db.tags)..where((t) => t.id.equals(tagId))).go();
    });
  }

  Future<Tag?> _findById(int tagId) {
    return (_db.select(
      _db.tags,
    )..where((t) => t.id.equals(tagId))).getSingleOrNull();
  }

  /// [draft]의 부모가 위계 규칙에 맞는지. 화면이 보여주는 후보
  /// (`TagHierarchy.parentCandidates`)와 같은 규칙이다.
  Future<bool> _canHaveParent(TagDraft draft) async {
    final parentId = draft.parentTagId;
    if (parentId == null) return true;
    if (parentId == draft.id) return false;

    final parent = await _findById(parentId);
    if (parent == null ||
        parent.parentTagId != null ||
        parent.categoryId != draft.categoryId) {
      return false;
    }

    final id = draft.id;
    if (id == null) return true;
    final children = await (_db.select(
      _db.tags,
    )..where((t) => t.parentTagId.equals(id))).get();
    return children.isEmpty;
  }

  /// 새 태그를 넣는다. 이름과 같은 표현이 없으면 이름을 추천 표현으로 함께 넣는다.
  Future<Tag> _insert(TagDraft draft) async {
    final tag = await _db
        .into(_db.tags)
        .insertReturning(
          TagsCompanion.insert(
            name: draft.name,
            categoryId: draft.categoryId,
            parentTagId: Value(draft.parentTagId),
          ),
        );

    final hasName = draft.aliases.any((a) => a.alias == draft.name);
    await _insertWords(tag.id, [
      ...draft.aliases,
      if (!hasName)
        TagAlias(alias: draft.name, confidence: AliasConfidence.ambiguous),
    ], draft.exclusions);
    return tag;
  }

  Future<void> _update(int id, TagDraft draft) async {
    await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
      TagsCompanion(
        name: Value(draft.name),
        categoryId: Value(draft.categoryId),
        parentTagId: Value(draft.parentTagId),
      ),
    );
    await (_db.update(_db.tags)..where((t) => t.parentTagId.equals(id))).write(
      TagsCompanion(categoryId: Value(draft.categoryId)),
    );

    await (_db.delete(_db.tagAliases)..where((t) => t.tagId.equals(id))).go();
    await (_db.delete(
      _db.tagExclusions,
    )..where((t) => t.tagId.equals(id))).go();
    await _insertWords(id, draft.aliases, draft.exclusions);
  }

  Future<void> _insertWords(
    int tagId,
    List<TagAlias> aliases,
    List<String> exclusions,
  ) async {
    await _db.batch((batch) {
      batch.insertAll(_db.tagAliases, [
        for (final alias in aliases)
          TagAliasesCompanion.insert(
            tagId: tagId,
            alias: alias.alias,
            confidence: alias.confidence,
          ),
      ]);
      batch.insertAll(_db.tagExclusions, [
        for (final word in exclusions)
          TagExclusionsCompanion.insert(tagId: tagId, word: word),
      ]);
    });
  }
}

@riverpod
TagRepository tagRepository(Ref ref) {
  return TagRepository(ref.watch(appDatabaseProvider));
}
