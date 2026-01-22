import 'package:flutter/material.dart';
import '../widgets/apple_asset_thumb.dart';

class DeletePlanScreen extends StatefulWidget {
  final String albumId;
  final String title;

  /// Each group is a list of assetIds (Strings)
  final List<List<String>> groups;
  final dynamic _selectedPassedFromPrevScreen;

  const DeletePlanScreen({
    super.key,
    required this.albumId,
    required this.title,
    required this.groups,
    required dynamic selectedPassedFromPrevScreen,
  }) : _selectedPassedFromPrevScreen = selectedPassedFromPrevScreen;

  @override
  State<DeletePlanScreen> createState() => _DeletePlanScreenState();
}

class _DeletePlanScreenState extends State<DeletePlanScreen> {
  late final List<_Group> _groups;
  late final Set<String> _toDelete;

  @override
  void initState() {
    super.initState();

    // Convert raw groups (List<String>) -> _Group(keepId, deleteIds)
    _groups = widget.groups.where((g) => g.length >= 2).map((ids) {
      final keepId = ids.first; // later we'll pick "best" automatically
      final deleteIds = ids.skip(1).toList();
      return _Group(keepId: keepId, deleteIds: deleteIds);
    }).toList();

    // By default, mark all non-keep items for deletion
    _toDelete = {for (final g in _groups) ...g.deleteIds};
  }

  @override
  Widget build(BuildContext context) {
    final groupCount = _groups.length;
    final deleteCount = _toDelete.length;
    final selectedCount = _groups.fold<int>(
      0,
      (s, g) => s + 1 + g.deleteIds.length,
    );
    final ungrouped =
        (widget._selectedPassedFromPrevScreen ?? 0) - selectedCount;

    return Scaffold(
      appBar: AppBar(
        title: Text('Similar groups ($groupCount)'),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _toDelete
                  ..clear()
                  ..addAll({for (final g in _groups) ...g.deleteIds});
              });
            },
            child: const Text('All'),
          ),
          TextButton(
            onPressed: () => setState(_toDelete.clear),
            child: const Text('Clear'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Album: ${widget.title}\n'
                'Groups: $groupCount\n'
                'Marked for delete: $deleteCount\n\n'
                'Tap a thumbnail to toggle delete.',
              ),
            ),
          ),
          const SizedBox(height: 14),

          ..._groups.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final g = entry.value;

            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Group $idx • ${g.deleteIds.length + 1} similar items',
                    ),
                    const SizedBox(height: 12),

                    // KEEP
                    Row(
                      children: [
                        AppleAssetThumb(assetId: g.keepId, size: 280),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Keep this one')),
                      ],
                    ),

                    const SizedBox(height: 14),
                    const Text('Delete candidates'),
                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: g.deleteIds.map((id) {
                        final checked = _toDelete.contains(id);

                        return InkWell(
                          onTap: () {
                            setState(() {
                              if (checked) {
                                _toDelete.remove(id);
                              } else {
                                _toDelete.add(id);
                              }
                            });
                          },
                          child: Stack(
                            children: [
                              AppleAssetThumb(assetId: id, size: 170),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Icon(
                                  checked
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 90),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ElevatedButton(
            onPressed: _toDelete.isEmpty
                ? null
                : () => Navigator.pop(context, _toDelete.toList()),
            child: Text('Continue ($deleteCount)'),
          ),
        ),
      ),
    );
  }
}

class _Group {
  final String keepId;
  final List<String> deleteIds;

  _Group({required this.keepId, required this.deleteIds});
}
