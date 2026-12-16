import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../core/labels.dart';
import '../search_providers.dart';

/// 필터의 장소 선택 시트. 이름 순 목록이고 골라도 닫히지 않는다.
Future<void> showPlaceFilterSheet(
  BuildContext context, {
  required Set<int> selected,
  required ValueChanged<Set<int>> onChanged,
}) {
  return _showSheet(
    context,
    _PlacePickerSheet(selected: selected, onChanged: onChanged),
  );
}

Future<void> _showSheet(BuildContext context, Widget sheet) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => sheet,
  );
}

Set<int> _toggled(Set<int> selected, int id) {
  return selected.contains(id) ? selected.difference({id}) : {...selected, id};
}

/// 제목, 검색칸, 목록으로 된 시트의 틀.
class _PickSheetFrame extends StatelessWidget {
  const _PickSheetFrame({
    required this.title,
    required this.hintText,
    required this.onQueryChanged,
    required this.body,
    this.action,
  });

  final String title;
  final String hintText;
  final ValueChanged<String> onQueryChanged;

  /// 제목 줄의 닫기 버튼 왼쪽.
  final Widget? action;

  final Widget body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title, style: theme.textTheme.titleMedium),
                      ),
                      ?action,
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('닫기'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    decoration: InputDecoration(
                      hintText: hintText,
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: onQueryChanged,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // 남는 높이만큼만 쓴다. 고정 비율로 잡으면 키보드가 올라왔을 때
            // 시트가 화면을 넘쳐서 bottom overflow가 난다.
            Flexible(child: body),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _EmptyText extends StatelessWidget {
  const _EmptyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _PlacePickerSheet extends ConsumerStatefulWidget {
  const _PlacePickerSheet({required this.selected, required this.onChanged});

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  ConsumerState<_PlacePickerSheet> createState() => _PlacePickerSheetState();
}

class _PlacePickerSheetState extends ConsumerState<_PlacePickerSheet> {
  String _query = '';
  late Set<int> _selected = widget.selected;

  void _select(Set<int> placeIds) {
    setState(() => _selected = placeIds);
    widget.onChanged(placeIds);
  }

  Widget _row(Place place) {
    return ListTile(
      title: Text(place.name),
      subtitle: Text(
        placeDetailLabel(isIndoor: place.isIndoor, surface: place.surface),
      ),
      trailing: _selected.contains(place.id)
          ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
          : null,
      onTap: () => _select(_toggled(_selected, place.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final places = ref.watch(searchPlacesProvider).value ?? const <Place>[];
    final query = _query.trim().toLowerCase();
    final matches = places.where(
      (place) => place.name.toLowerCase().contains(query),
    );

    return _PickSheetFrame(
      title: '장소 선택',
      hintText: '장소 검색',
      action: _selected.isEmpty
          ? null
          : TextButton(
              onPressed: () => _select(const {}),
              child: const Text('모두 해제'),
            ),
      onQueryChanged: (value) => setState(() => _query = value),
      body: matches.isEmpty
          ? const _EmptyText('일치하는 장소가 없어요.')
          : ListView(
              shrinkWrap: true,
              children: [for (final place in matches) _row(place)],
            ),
    );
  }
}
