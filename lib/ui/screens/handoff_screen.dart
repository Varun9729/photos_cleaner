import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../widgets/ios_card.dart';
import '../widgets/formatters.dart';

class HandoffScreen extends StatelessWidget {
  const HandoffScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final count = appState.markedCount;
    final bytes = appState.markedBytes;

    return Scaffold(
      appBar: AppBar(title: const Text('Delete Plan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          IOSCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Summary',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  '$count items marked',
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 6),
                Text(
                  'Estimated space: ${formatBytes(bytes)}',
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Next: We’ll wire Google Photos Picker + a compliant “handoff” flow.\n\nBecause Google Photos doesn’t allow full-library deletion via API, we’ll guide the user to delete inside Google Photos (or export a list).',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IOSCard(
            onTap: () {
              // Placeholder. Later: deep link or open instructions.
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('TODO: Open Google Photos / instructions'),
                ),
              );
            },
            child: const Row(
              children: [
                Icon(Icons.open_in_new),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Open Google Photos (placeholder)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                Icon(Icons.chevron_right, color: Color(0xFF9CA3AF)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
