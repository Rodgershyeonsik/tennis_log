import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../db/app_database.dart';
import '../db/database_provider.dart';
import '../../domain/models/tag_category.dart';

part 'tag_category_repository.g.dart';

/// 태그 분류 읽기.
class TagCategoryRepository {
  TagCategoryRepository(this._db);

  final AppDatabase _db;

  /// 분류 전체, 분류 순서.
  Stream<List<TagCategory>> watchAll() {
    final query = _db.select(_db.tagCategories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return query.map((row) => row.toDomain()).watch();
  }
}

extension TagCategoryRowMapping on TagCategoryRow {
  TagCategory toDomain() {
    return TagCategory(
      id: id,
      name: name,
      sortOrder: sortOrder,
      showInStats: showInStats,
    );
  }
}

@riverpod
TagCategoryRepository tagCategoryRepository(Ref ref) {
  return TagCategoryRepository(ref.watch(appDatabaseProvider));
}
