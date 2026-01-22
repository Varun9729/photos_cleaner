import 'dart:math';

import '../models/media_item.dart';
import '../models/duplicate_group.dart';

class MockRepo {
  static final Random _r = Random(42);

  static List<DuplicateGroup> makeDuplicateGroups({int groupCount = 12}) {
    final now = DateTime.now();
    final groups = <DuplicateGroup>[];

    for (var g = 0; g < groupCount; g++) {
      final count = 2 + _r.nextInt(4); // 2..5
      final baseW = [1170, 1284, 3024, 4032][_r.nextInt(4)];
      final baseH = [2532, 2778, 1964, 3024][_r.nextInt(4)];
      final created = now.subtract(Duration(days: _r.nextInt(365)));

      final items = List.generate(count, (i) {
        final isBest = i == 0;
        final w = isBest ? baseW : (baseW - _r.nextInt(300));
        final h = isBest ? baseH : (baseH - _r.nextInt(300));
        final bytes =
            (w * h * (isBest ? 0.45 : 0.35)).round() * 2; // rough estimate
        final kind = _r.nextBool() ? MediaKind.photo : MediaKind.screenshot;

        return MediaItem(
          id: 'm_${g}_$i',
          title: kind == MediaKind.screenshot ? 'Screenshot' : 'Photo',
          createdAt: created.add(Duration(minutes: _r.nextInt(1800))),
          width: w < 320 ? 320 : w,
          height: h < 320 ? 320 : h,
          sizeBytesEst: bytes < 80_000 ? 80_000 : bytes,
          kind: kind,
          thumbSeed: 'g${g}_i$i',
        );
      });

      items.sort((a, b) => (b.width * b.height).compareTo(a.width * a.height));
      final best = items.first;

      groups.add(
        DuplicateGroup(id: 'dg_$g', items: items, bestItemId: best.id),
      );
    }

    return groups;
  }
}
