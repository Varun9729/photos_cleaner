import 'media_item.dart';

class DuplicateGroup {
  final String id;
  final List<MediaItem> items;
  final String bestItemId;

  const DuplicateGroup({
    required this.id,
    required this.items,
    required this.bestItemId,
  });

  MediaItem get best =>
      items.firstWhere((e) => e.id == bestItemId, orElse: () => items.first);

  List<MediaItem> get others =>
      items.where((e) => e.id != bestItemId).toList(growable: false);

  int get reclaimableBytes =>
      others.fold<int>(0, (sum, e) => sum + e.sizeBytesEst);
}
