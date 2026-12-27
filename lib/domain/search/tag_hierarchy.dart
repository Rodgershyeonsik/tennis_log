import '../models/tag_category.dart';
import 'search_models.dart';

/// 태그의 부모·자식 관계.
class TagHierarchy {
  TagHierarchy(List<SearchTag> tags)
    : _tagsById = {for (final tag in tags) tag.id: tag},
      _childrenByParent = _groupByParent(tags);

  final Map<int, SearchTag> _tagsById;
  final Map<int, List<SearchTag>> _childrenByParent;

  static Map<int, List<SearchTag>> _groupByParent(List<SearchTag> tags) {
    final children = <int, List<SearchTag>>{};
    for (final tag in tags) {
      final parentId = tag.parentTagId;
      if (parentId != null) {
        children.putIfAbsent(parentId, () => []).add(tag);
      }
    }
    return children;
  }

  Iterable<SearchTag> get tags => _tagsById.values;

  /// 태그가 있는 분류. 분류 순서다.
  late final List<TagCategory> categories = {
    for (final tag in tags) tag.category,
  }.toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  SearchTag? tagOf(int tagId) => _tagsById[tagId];

  List<SearchTag> childrenOf(int tagId) {
    return _childrenByParent[tagId] ?? const [];
  }

  /// [categoryId] 분류의 태그가 부모로 고를 수 있는 태그. 이름 순이다.
  ///
  /// 위계는 2단계까지라 부모가 없는 태그만 고를 수 있고, 자식이 있는 태그는 부모를
  /// 가질 수 없다. [tagId]는 편집 중인 태그이고, 새 태그면 null이다.
  List<SearchTag> parentCandidates({required int categoryId, int? tagId}) {
    if (tagId != null && childrenOf(tagId).isNotEmpty) return const [];
    return tags
        .where(
          (tag) =>
              tag.category.id == categoryId &&
              tag.id != tagId &&
              tag.parentTagId == null,
        )
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  /// [tagId] 자신과 모든 자손의 id.
  Set<int> withDescendants(int tagId) {
    final ids = <int>{};
    final pending = [tagId];
    while (pending.isNotEmpty) {
      final id = pending.removeLast();
      if (!ids.add(id)) continue;
      pending.addAll(childrenOf(id).map((child) => child.id));
    }
    return ids;
  }

  /// [tags]를 칩 줄로 묶는다. 같은 단계의 자식 없는 태그는 한 줄에 먼저 모으고,
  /// 자식이 있는 태그는 한 줄을 따로 차지하며 바로 아래에 자식 줄이 온다.
  /// 줄 안은 이름 순이다.
  ///
  /// 부모가 [tags]에 없는 태그는 최상위로 놓는다.
  List<({int depth, List<SearchTag> tags})> chipRows(Iterable<SearchTag> tags) {
    final ids = {for (final tag in tags) tag.id};
    final rows = <({int depth, List<SearchTag> tags})>[];

    List<SearchTag> childrenIn(SearchTag tag) {
      return childrenOf(tag.id).where((c) => ids.contains(c.id)).toList();
    }

    void addRows(Iterable<SearchTag> siblings, int depth) {
      final sorted = siblings.toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      final leaves = sorted.where((tag) => childrenIn(tag).isEmpty).toList();
      if (leaves.isNotEmpty) rows.add((depth: depth, tags: leaves));

      for (final tag in sorted) {
        final children = childrenIn(tag);
        if (children.isEmpty) continue;
        rows.add((depth: depth, tags: [tag]));
        addRows(children, depth + 1);
      }
    }

    addRows(tags.where((tag) => !ids.contains(tag.parentTagId)), 0);
    return rows;
  }
}
