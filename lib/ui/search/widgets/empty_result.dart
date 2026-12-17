import 'package:flutter/material.dart';

/// 조건에 맞는 결과가 없을 때의 안내와, 걸린 조건을 푸는 버튼.
class EmptyResult extends StatelessWidget {
  const EmptyResult({
    super.key,
    required this.message,
    this.onClearEvaluations,
    this.onResetFilter,
  });

  final String message;

  /// null이면 `평가 선택 해제`를 숨긴다.
  final VoidCallback? onClearEvaluations;

  /// null이면 `필터 초기화`를 숨긴다.
  final VoidCallback? onResetFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              if (onClearEvaluations != null)
                TextButton(
                  onPressed: onClearEvaluations,
                  child: const Text('평가 선택 해제'),
                ),
              if (onResetFilter != null)
                TextButton(
                  onPressed: onResetFilter,
                  child: const Text('필터 초기화'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
