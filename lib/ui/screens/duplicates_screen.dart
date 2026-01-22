import 'package:flutter/material.dart';

import '../../routes.dart';
import '../../state/app_state.dart';
import '../../models/duplicate_group.dart';
import '../widgets/ios_card.dart';
import '../widgets/ios_pill.dart';
import '../widgets/thumb_tile.dart';
import '../widgets/formatters.dart';

class DuplicatesScreen extends StatefulWidget {
  const DuplicatesScreen({super.key});

  @override
  State<DuplicatesScreen> createState() => _DuplicatesScreenState();
}

class _DuplicatesScreenState extends State<DuplicatesScreen> {
  @override
  void initState() {
    super.initState();
    appState.addListener(_onState);
  }

  @override
  void dispose() {
    appState.removeListener(_onState);
    super.dispose();
  }

  void _onState() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final groups = appState.duplicateGroups;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Duplicates'),
        actions: [
          TextButton(
            onPressed: appState.clearAllMarks,
            child: const Text('Reset'),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        itemCount: groups.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == groups.length) {
            return IOSCard(
              onTap: () => Navigator.pushNamed(context, Routes.review),
              child: Row(
                children: [
                  IOSPill(
                    text: '${formatBytes(appState.markedBytes)} selected',
                    icon: Icons.delete_outline,
                    bg: const Color(0xFFFFF1F2),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${appState.markedCount} items marked',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Color(0xFF9CA3AF)),
                ],
              ),
            );
          }

          final group = groups[index];
          return _DuplicateGroupCard(group: group);
        },
      ),
    );
  }
}

class _DuplicateGroupCard extends StatelessWidget {
  final DuplicateGroup group;

  const _DuplicateGroupCard({required this.group});

  @override
  Widget build(BuildContext context) {
    return IOSCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Group',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF6B7280),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${group.items.length} items',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => appState.keepOnlyBestInGroup(group),
                child: const Text('Keep best'),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Best item row
          Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: ThumbTile(
                  seed: group.best.thumbSeed,
                  kind: group.best.kind,
                  radius: 14,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _Meta(group: group)),
            ],
          ),

          const SizedBox(height: 12),

          // Others row (the ones we likely delete)
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: group.others.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final m = group.others[i];
                final isMarked = appState.markedForDeletion.contains(m.id);

                return GestureDetector(
                  onTap: () => appState.markDelete(m.id, !isMarked),
                  child: Stack(
                    children: [
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: ThumbTile(
                          seed: m.thumbSeed,
                          kind: m.kind,
                          radius: 14,
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: isMarked
                                ? const Color(0xFFFF3B30)
                                : Colors.white.withOpacity(0.90),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            isMarked ? Icons.check : Icons.add,
                            size: 14,
                            color: isMarked ? Colors.white : Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Reclaimable: ${formatBytes(group.reclaimableBytes)}',
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final DuplicateGroup group;
  const _Meta({required this.group});

  @override
  Widget build(BuildContext context) {
    final b = group.best;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${b.title} • ${b.width}×${b.height}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          '${formatDate(b.createdAt)} • ${formatBytes(b.sizeBytesEst)}',
          style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tap a thumbnail to mark/unmark for deletion.',
          style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
        ),
      ],
    );
  }
}
