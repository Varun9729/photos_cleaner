import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../routes.dart';
import '../../state/app_state.dart';
import '../widgets/ios_card.dart';
import '../widgets/thumb_tile.dart';
import '../widgets/formatters.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final FocusNode _focusNode;
  late final List<_ReviewItem> _queue;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();

    _queue = appState.duplicateGroups
        .expand((g) => g.items)
        .where((m) => appState.markedForDeletion.contains(m.id))
        .map((m) => _ReviewItem(mediaId: m.id))
        .toList();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });

    appState.addListener(_onState);
  }

  @override
  void dispose() {
    appState.removeListener(_onState);
    _focusNode.dispose();
    super.dispose();
  }

  void _onState() => setState(() {});

  void _next() {
    if (_queue.isEmpty) return;
    setState(() => _index = (_index + 1).clamp(0, _queue.length - 1));
  }

  void _prev() {
    if (_queue.isEmpty) return;
    setState(() => _index = (_index - 1).clamp(0, _queue.length - 1));
  }

  void _keepCurrent() {
    final item = _currentMedia;
    if (item == null) return;
    appState.markDelete(item.id, false);
    _refreshQueueAndStaySafe();
  }

  void _deleteCurrent() {
    final item = _currentMedia;
    if (item == null) return;
    appState.markDelete(item.id, true);
    _refreshQueueAndStaySafe();
  }

  void _refreshQueueAndStaySafe() {
    final ids = appState.markedForDeletion;
    _queue
      ..clear()
      ..addAll(
        appState.duplicateGroups
            .expand((g) => g.items)
            .where((m) => ids.contains(m.id))
            .map((m) => _ReviewItem(mediaId: m.id)),
      );

    if (_queue.isEmpty) {
      setState(() => _index = 0);
      return;
    }
    if (_index >= _queue.length) {
      setState(() => _index = _queue.length - 1);
    } else {
      setState(() {});
    }
  }

  dynamic get _currentMedia {
    if (_queue.isEmpty) return null;
    final id = _queue[_index].mediaId;
    return appState.duplicateGroups
        .expand((g) => g.items)
        .firstWhere((m) => m.id == id);
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentMedia;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pushNamed(context, Routes.handoff),
            child: const Text('Next'),
          ),
        ],
      ),
      body: Focus(
        focusNode: _focusNode,
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;

          final key = event.logicalKey;
          if (key == LogicalKeyboardKey.keyK) {
            _keepCurrent();
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.keyD) {
            _deleteCurrent();
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowRight) {
            _next();
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowLeft) {
            _prev();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: _queue.isEmpty
              ? IOSCard(
                  child: const Text(
                    'No items marked yet.\nGo to Duplicates and mark some for deletion.',
                    style: TextStyle(fontSize: 15, height: 1.4),
                  ),
                )
              : IOSCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${_index + 1} / ${_queue.length}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'K = Keep   D = Delete',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AspectRatio(
                        aspectRatio: 1,
                        child: ThumbTile(
                          seed: current.thumbSeed,
                          kind: current.kind,
                          radius: 18,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${current.title} • ${current.width}×${current.height}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${formatDate(current.createdAt)} • ${formatBytes(current.sizeBytesEst)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _keepCurrent,
                              child: const Text('Keep'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: _deleteCurrent,
                              child: const Text('Delete'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: _prev,
                              child: const Text('Previous'),
                            ),
                          ),
                          Expanded(
                            child: TextButton(
                              onPressed: _next,
                              child: const Text('Next'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _ReviewItem {
  final String mediaId;
  const _ReviewItem({required this.mediaId});
}
