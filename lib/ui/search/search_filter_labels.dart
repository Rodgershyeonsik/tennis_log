import '../../data/db/enums.dart';
import '../../domain/search/search_filter.dart';
import '../core/formatters.dart';
import '../core/labels.dart';

extension PeriodPresetLabel on PeriodPreset {
  String get label => switch (this) {
    PeriodPreset.oneMonth => '1개월',
    PeriodPreset.threeMonths => '3개월',
    PeriodPreset.sixMonths => '6개월',
    PeriodPreset.thisYear => '올해',
  };
}

/// 범위의 표기. 예: `전체`, `최근 3개월`, `최근 10세션`, `26/7/1 – 26/9/30`
String searchScopeLabel(SearchScope scope) {
  return switch (scope) {
    SearchScopeAll() => '전체',
    SearchScopePreset(preset: PeriodPreset.thisYear) => '올해',
    SearchScopePreset(:final preset) => '최근 ${preset.label}',
    SearchScopeCustom(:final start, :final end) =>
      '${Formatters.shortDate(start)} – ${Formatters.shortDate(end)}',
    SearchScopeRecentSessions(:final count) => '최근 $count세션',
  };
}

/// 평가 조건의 표기. 일지 화면의 `없음`은 조건으로 쓰면 뜻이 흐려서 풀어 쓴다.
String evaluationFilterLabel(MemoEvaluation value) {
  return value == MemoEvaluation.none ? '평가 없음' : value.label;
}

/// 통계 제목에 쓸 켠 평가의 표기. 토글 순서다. 예: `잘함·못함`. 안 켰으면 비어 있다.
String evaluationsTitleLabel(Set<MemoEvaluation> evaluations) {
  return [
    for (final value in MemoEvaluation.values)
      if (evaluations.contains(value)) evaluationFilterLabel(value),
  ].join('·');
}

String indoorFilterLabel(bool isIndoor) => isIndoor ? '실내' : '야외';

String conditionFilterLabel(int? score) {
  return score == null ? '기록 없음' : conditionLabel(score);
}

String cueAppliedFilterLabel(CueApplied? value) => value?.label ?? '기록 없음';

/// 요약 막대와 필터 시트 아래쪽에 쓸, 걸린 세션 조건의 표기. 필터 시트의 순서대로다. 범위는 전체가 아닐
/// 때만 나오고, 평가는 결과 탭의 토글에 보이므로 뺀다.
///
/// "됨", "기록 없음"은 그것만 봐서는 무슨 조건인지 알 수 없어서 앞에 이름을 붙인다.
/// [includeDefaults]면 범위와 세션 유형은 제한이 없어도 `전체 기간`, `모든 세션`으로 쓴다.
///
/// [placeNames]에 없는 장소는 건너뛴다(장소 목록을 아직 읽는 중).
List<String> activeFilterLabels(
  SearchFilter filter, {
  required Map<int, String> placeNames,
  bool includeDefaults = false,
}) {
  return [
    if (filter.scope is! SearchScopeAll)
      searchScopeLabel(filter.scope)
    else if (includeDefaults)
      '전체 기간',
    if (includeDefaults && filter.sessionTypes.isEmpty) '모든 세션',
    for (final value in SessionType.values)
      if (filter.sessionTypes.contains(value)) value.label,
    for (final value in SurfaceType.values)
      if (filter.surfaces.contains(value)) value.label,
    for (final value in const [true, false])
      if (filter.indoorOptions.contains(value)) indoorFilterLabel(value),
    for (final id in filter.placeIds) ?placeNames[id],
    for (final value in const [1, 2, 3, null])
      if (filter.conditionScores.contains(value))
        '컨디션 ${conditionFilterLabel(value)}',
    for (final value in const [...CueApplied.values, null])
      if (filter.cueApplied.contains(value))
        '큐 ${cueAppliedFilterLabel(value)}',
  ];
}

/// 걸린 조건 표기를 ` · `로 잇되, 줄은 조건 사이에서만 바뀌게 한다.
///
/// 한글은 글자 사이 어디서든 줄이 바뀌므로, 조건 안의 글자 사이에 U+2060을 넣고
/// 공백은 U+00A0으로 바꾼다.
String joinFilterLabels(List<String> labels) {
  return labels.map(_keepTogether).join('\u00A0· ');
}

String _keepTogether(String label) {
  return label.runes
      .map((rune) => rune == 0x20 ? '\u00A0' : String.fromCharCode(rune))
      .join('\u2060');
}
