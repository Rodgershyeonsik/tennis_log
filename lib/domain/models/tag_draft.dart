import 'package:freezed_annotation/freezed_annotation.dart';

import '../tagging/tag_dictionary.dart';

part 'tag_draft.freezed.dart';

/// 태그 추가·편집 화면에서 한 번에 저장하는 값들.
@freezed
abstract class TagDraft with _$TagDraft {
  const factory TagDraft({
    /// null이면 새 태그다.
    int? id,
    required String name,
    required int categoryId,
    int? parentTagId,
    @Default([]) List<TagAlias> aliases,
    @Default([]) List<String> exclusions,
  }) = _TagDraft;
}

/// 태그 저장 결과. [saved]가 아니면 아무것도 바뀌지 않았다.
enum TagSaveResult {
  saved,
  emptyName,
  duplicateName,

  /// 위계 규칙에 맞지 않는 부모.
  invalidParent,
}
