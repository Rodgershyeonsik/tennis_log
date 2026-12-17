import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/enums.dart';
import '../../core/widgets/evaluation_display.dart';
import '../search_filter_labels.dart';
import '../search_notifier.dart';

/// 결과 탭 맨 위 줄. 왼쪽은 평가 토글, 오른쪽은 탭마다 다른 [trailing]이다.
///
/// 두 탭이 같은 평가 조건(`SearchFilter.evaluations`)을 켜고 끈다.
class EvaluationToggleRow extends ConsumerWidget {
  const EvaluationToggleRow({super.key, this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      searchProvider.select((state) => state.filter.evaluations),
    );
    final notifier = ref.read(searchProvider.notifier);

    return Padding(
      // 버튼 둘레의 터치 영역 여백(4)과 합쳐 보이는 왼쪽 끝이 16이 된다.
      padding: const EdgeInsets.fromLTRB(12, 2, 16, 2),
      child: Row(
        children: [
          for (final value in MemoEvaluation.values)
            _EvaluationToggle(
              value: value,
              selected: selected.contains(value),
              onPressed: () => notifier.toggleEvaluation(value),
            ),
          const SizedBox(width: 8),
          Expanded(
            // 좁은 폭이나 큰 글씨에서는 줄을 바꾸지 않고 줄인다.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: trailing,
            ),
          ),
        ],
      ),
    );
  }
}

class _EvaluationToggle extends StatelessWidget {
  const _EvaluationToggle({
    required this.value,
    required this.selected,
    required this.onPressed,
  });

  final MemoEvaluation value;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return IconButton(
      tooltip: evaluationFilterLabel(value),
      isSelected: selected,
      onPressed: onPressed,
      // 보이는 버튼은 작아도 누르는 영역은 48dp다.
      style: IconButton.styleFrom(
        fixedSize: const Size(40, 32),
        minimumSize: Size.zero,
        padding: EdgeInsets.zero,
        iconSize: 18,
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.padded,
        backgroundColor: selected ? scheme.primaryContainer : null,
        side: selected
            ? BorderSide.none
            : BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(evaluationIcon(value), color: evaluationColor(context, value)),
    );
  }
}
