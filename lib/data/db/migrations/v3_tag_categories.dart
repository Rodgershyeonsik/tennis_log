import 'package:drift/drift.dart';

/// 스키마 2의 `tags.category` 값과, 그 값이 옮겨 갈 분류. 목록 순서가 분류 순서다.
const _categories = [
  (oldValue: 'technique', name: '기술', showInStats: true),
  (oldValue: 'form', name: '폼', showInStats: true),
  (oldValue: 'footwork', name: '풋워크', showInStats: false),
  (oldValue: 'situation', name: '상황', showInStats: true),
  (oldValue: 'body', name: '신체', showInStats: false),
  (oldValue: 'conditionFactor', name: '컨디션', showInStats: false),
];

/// 스키마 2 → 3. 태그 분류를 텍스트 enum에서 `tag_categories` 테이블로 옮긴다
/// (명세 `06_tag_management.md` 2번).
///
/// `tags`는 컬럼을 바꾸려고 다시 만든다. id를 그대로 복사하므로 부모, 인식 표현,
/// 제외 단어, 메모 연결은 바뀌지 않는다.
///
/// v2 마이그레이션과 같은 이유로 SQL을 고정해 두고, 시드 상수도 쓰지 않는다.
Future<void> migrateToV3TagCategories(GeneratedDatabase db) async {
  // 켜져 있으면 옛 tags를 지울 때 cascade로 메모 연결까지 지워진다. 트랜잭션
  // 안에서는 바꿀 수 없어서 먼저 끈다. beforeOpen이 다시 켠다.
  await db.customStatement('PRAGMA foreign_keys = OFF');

  await db.transaction(() async {
    await db.customStatement(
      'CREATE TABLE "tag_categories" ('
      '"id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      '"name" TEXT NOT NULL UNIQUE, '
      '"sort_order" INTEGER NOT NULL, '
      '"show_in_stats" INTEGER NOT NULL DEFAULT 0 '
      'CHECK ("show_in_stats" IN (0, 1)), '
      '"created_at" TEXT NOT NULL)',
    );
    await db.customStatement(
      'CREATE TABLE "tags_new" ('
      '"id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      '"name" TEXT NOT NULL UNIQUE, '
      '"category_id" INTEGER NOT NULL REFERENCES tag_categories (id), '
      '"parent_tag_id" INTEGER NULL REFERENCES tags (id), '
      '"is_archived" INTEGER NOT NULL DEFAULT 0 '
      'CHECK ("is_archived" IN (0, 1)), '
      '"created_at" TEXT NOT NULL)',
    );

    final now = DateTime.now();
    for (final (index, category) in _categories.indexed) {
      final categoryId = await db.customInsert(
        'INSERT INTO tag_categories '
        '(name, sort_order, show_in_stats, created_at) VALUES (?, ?, ?, ?)',
        variables: [
          Variable<String>(category.name),
          Variable<int>(index),
          Variable<bool>(category.showInStats),
          Variable<DateTime>(now),
        ],
      );
      await db.customInsert(
        'INSERT INTO tags_new '
        '(id, name, category_id, parent_tag_id, is_archived, created_at) '
        'SELECT id, name, ?, parent_tag_id, is_archived, created_at '
        'FROM tags WHERE category = ?',
        variables: [
          Variable<int>(categoryId),
          Variable<String>(category.oldValue),
        ],
      );
    }

    // 옛 테이블의 인덱스도 함께 지워진다.
    await db.customStatement('DROP TABLE tags');
    await db.customStatement('ALTER TABLE tags_new RENAME TO tags');
    await db.customStatement(
      'CREATE INDEX tags_category_id ON tags (category_id)',
    );
    await db.customStatement(
      'CREATE INDEX tags_parent_tag_id ON tags (parent_tag_id)',
    );

    // 부모·표현·메모가 가리키는 태그가 빠졌으면 여기서 걸린다. 던지면 전부 되돌아간다.
    final broken = await db.customSelect('PRAGMA foreign_key_check').get();
    if (broken.isNotEmpty) {
      throw StateError('태그 분류 이전 후 끊긴 연결이 ${broken.length}개 있다.');
    }

    // drift는 onUpgrade가 끝난 뒤에 버전을 적는다. 그 사이에 앱이 꺼지면 다음
    // 실행에서 다시 돌다가 `table already exists`로 계속 실패하므로 함께 적는다.
    await db.customStatement('PRAGMA user_version = 3');
  });
}
