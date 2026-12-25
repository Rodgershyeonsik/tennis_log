import 'package:tennis_log/domain/models/tag_category.dart';

/// DB 없이 통계를 테스트할 때 쓰는 분류. 이름·순서·통계에 보이기가 시드와 같다.
abstract final class TestCategories {
  static const technique = TagCategory(
    id: 1,
    name: '기술',
    sortOrder: 0,
    showInStats: true,
  );
  static const form = TagCategory(
    id: 2,
    name: '폼',
    sortOrder: 1,
    showInStats: true,
  );
  static const footwork = TagCategory(
    id: 3,
    name: '풋워크',
    sortOrder: 2,
    showInStats: false,
  );
  static const situation = TagCategory(
    id: 4,
    name: '상황',
    sortOrder: 3,
    showInStats: true,
  );
  static const body = TagCategory(
    id: 5,
    name: '신체',
    sortOrder: 4,
    showInStats: false,
  );
  static const conditionFactor = TagCategory(
    id: 6,
    name: '컨디션',
    sortOrder: 5,
    showInStats: false,
  );
}
