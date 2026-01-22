enum MediaKind { photo, screenshot, video }

class MediaItem {
  final String id;
  final String title;
  final DateTime createdAt;
  final int width;
  final int height;
  final int sizeBytesEst;
  final MediaKind kind;
  final String thumbSeed;

  const MediaItem({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.width,
    required this.height,
    required this.sizeBytesEst,
    required this.kind,
    required this.thumbSeed,
  });
}
