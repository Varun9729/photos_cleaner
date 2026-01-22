import 'package:flutter/foundation.dart';

import '../data/mock_repo.dart';
import '../models/duplicate_group.dart';

class AppState extends ChangeNotifier {
  AppState() : duplicateGroups = MockRepo.makeDuplicateGroups();

  final List<DuplicateGroup> duplicateGroups;
  String? googleAccessToken;
  final Set<String> markedForDeletion = <String>{}; // mediaId

  int get markedCount => markedForDeletion.length;

  int get markedBytes => duplicateGroups
      .expand((g) => g.items)
      .where((m) => markedForDeletion.contains(m.id))
      .fold<int>(0, (sum, m) => sum + m.sizeBytesEst);

  int get totalReclaimableBytes =>
      duplicateGroups.fold<int>(0, (sum, g) => sum + g.reclaimableBytes);

  void markDelete(String mediaId, bool value) {
    if (value) {
      markedForDeletion.add(mediaId);
    } else {
      markedForDeletion.remove(mediaId);
    }
    notifyListeners();
  }

  void keepOnlyBestInGroup(DuplicateGroup group) {
    for (final m in group.others) {
      markedForDeletion.add(m.id);
    }
    markedForDeletion.remove(group.bestItemId);
    notifyListeners();
  }

  void clearAllMarks() {
    markedForDeletion.clear();
    notifyListeners();
  }
}

/// Simple singleton for prototype.
/// Later we’ll swap this with Riverpod/BLoC cleanly.
final appState = AppState();
