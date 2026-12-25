import 'package:freezed_annotation/freezed_annotation.dart';

part 'tag_category.freezed.dart';

/// 태그 분류. 통계처럼 DB를 모르는 코드가 쓴다.
@freezed
abstract class TagCategory with _$TagCategory {
  const factory TagCategory({
    required int id,
    required String name,

    /// 작을수록 먼저 나온다.
    required int sortOrder,

    /// 통계에 보이기.
    required bool showInStats,
  }) = _TagCategory;
}
