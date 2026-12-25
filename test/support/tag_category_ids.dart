import 'package:tennis_log/data/db/app_database.dart';

/// 분류 이름으로 id를 찾는다.
Future<int> categoryIdOf(AppDatabase db, String name) async {
  final row = await (db.select(
    db.tagCategories,
  )..where((t) => t.name.equals(name))).getSingle();
  return row.id;
}
