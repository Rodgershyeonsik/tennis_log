import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_log/data/db/app_database.dart';

import '../../support/schema_v2.dart';

const _at = '2026-10-01T00:00:00.000';

/// 분류마다 태그 하나 이상, 부모·자식, 빈 id(3), 보관 태그를 섞은 스키마 2 데이터.
const _data =
    '''
INSERT INTO sessions (id, date, status, tag_reviewed, created_at, updated_at)
  VALUES (1, '$_at', 'complete', 1, '$_at', '$_at');
INSERT INTO memos (id, session_id, content, order_index, evaluation, evaluation_status, created_at, updated_at) VALUES
  (1, 1, '백발리 굿', 0, 'good', 'confirmed', '$_at', '$_at'),
  (2, 1, '잠 부족', 1, 'none', 'confirmed', '$_at', '$_at');
INSERT INTO tags (id, name, category, parent_tag_id, is_archived, created_at) VALUES
  (1, '백발리', 'technique', 7, 0, '$_at'),
  (2, '토스', 'form', NULL, 0, '$_at'),
  (4, '스플릿', 'footwork', NULL, 0, '$_at'),
  (5, '찬스볼', 'situation', NULL, 1, '$_at'),
  (6, '무릎', 'body', NULL, 0, '$_at'),
  (7, '발리', 'technique', NULL, 0, '$_at'),
  (8, '수면', 'conditionFactor', NULL, 0, '$_at');
INSERT INTO tag_aliases (id, tag_id, alias, confidence) VALUES
  (1, 1, '백발리', 'sure'), (2, 7, '발리', 'sure'), (5, 8, '잠 ', 'ambiguous');
INSERT INTO tag_exclusions (id, tag_id, word) VALUES (1, 7, '발리볼');
INSERT INTO memo_tags (memo_id, tag_id, source, status) VALUES
  (1, 1, 'auto', 'confirmed'),
  (1, 7, 'auto', 'rejected'),
  (2, 8, 'auto', 'suggested'),
  (2, 6, 'manual', 'confirmed');
''';

/// 스키마 2 → 3 마이그레이션(명세 06 2번).
void main() {
  AppDatabase openV2({bool foreignKeysOn = false}) {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(schemaV2);
          raw.execute(_data);
          raw.execute('PRAGMA user_version = 2');
          if (foreignKeysOn) raw.execute('PRAGMA foreign_keys = ON');
        },
      ),
    );
    addTearDown(db.close);
    return db;
  }

  Future<List<List<Object?>>> rowsOf(AppDatabase db, String sql) async {
    final rows = await db.customSelect(sql).get();
    return [for (final row in rows) row.data.values.toList()];
  }

  // 외래키가 켜진 채로 옛 tags를 지우면 cascade로 연결이 사라진다.
  for (final foreignKeysOn in [false, true]) {
    test('태그와 메모 연결이 그대로다 (외래키 ${foreignKeysOn ? '켬' : '끔'})', () async {
      final db = openV2(foreignKeysOn: foreignKeysOn);

      expect(
        await rowsOf(
          db,
          'SELECT t.id, t.name, c.name AS category, t.parent_tag_id, t.is_archived, '
          't.created_at FROM tags t '
          'JOIN tag_categories c ON c.id = t.category_id ORDER BY t.id',
        ),
        [
          [1, '백발리', '기술', 7, 0, _at],
          [2, '토스', '폼', null, 0, _at],
          [4, '스플릿', '풋워크', null, 0, _at],
          [5, '찬스볼', '상황', null, 1, _at],
          [6, '무릎', '신체', null, 0, _at],
          [7, '발리', '기술', null, 0, _at],
          [8, '수면', '컨디션', null, 0, _at],
        ],
      );
      expect(await rowsOf(db, 'SELECT * FROM tag_aliases ORDER BY id'), [
        [1, 1, '백발리', 'sure'],
        [2, 7, '발리', 'sure'],
        [5, 8, '잠 ', 'ambiguous'],
      ]);
      expect(await rowsOf(db, 'SELECT * FROM tag_exclusions'), [
        [1, 7, '발리볼'],
      ]);
      expect(
        await rowsOf(db, 'SELECT * FROM memo_tags ORDER BY memo_id, tag_id'),
        [
          [1, 1, 'auto', 'confirmed'],
          [1, 7, 'auto', 'rejected'],
          [2, 6, 'manual', 'confirmed'],
          [2, 8, 'auto', 'suggested'],
        ],
      );
    });
  }

  test('분류 6개의 순서와 통계에 보이기가 새로 설치한 DB와 같다', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);

    const sql =
        'SELECT id, name, sort_order, show_in_stats FROM tag_categories '
        'ORDER BY sort_order';
    final migrated = await rowsOf(openV2(), sql);
    expect(migrated, hasLength(6));
    expect(migrated, await rowsOf(fresh, sql));
  });

  test('올린 DB의 구조가 새로 만든 DB와 같다', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);

    const sql =
        'SELECT name, sql FROM sqlite_master '
        "WHERE name NOT LIKE 'sqlite_%' ORDER BY name";
    expect(await rowsOf(openV2(), sql), await rowsOf(fresh, sql));
  });

  test('올린 뒤에도 외래키가 동작한다', () async {
    final db = openV2();

    // 태그가 남은 분류는 지울 수 없다.
    await expectLater(db.delete(db.tagCategories).go(), throwsA(anything));
    // 태그를 지우면 표현과 메모 연결이 함께 지워진다.
    await (db.delete(db.tags)..where((t) => t.id.equals(8))).go();
    expect(
      await rowsOf(db, 'SELECT * FROM memo_tags WHERE tag_id = 8'),
      isEmpty,
    );
    expect(
      await rowsOf(db, 'SELECT * FROM tag_aliases WHERE tag_id = 8'),
      isEmpty,
    );
  });
}
