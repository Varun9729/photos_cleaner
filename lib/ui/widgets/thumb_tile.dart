import 'package:flutter/material.dart';
import '../../models/media_item.dart';

class ThumbTile extends StatelessWidget {
  final String seed;
  final double radius;
  final MediaKind kind;

  const ThumbTile({
    super.key,
    required this.seed,
    required this.kind,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final hash = seed.codeUnits.fold<int>(0, (a, b) => a + b);
    final hue = (hash % 360).toDouble();
    final color = HSVColor.fromAHSV(1, hue, 0.25, 0.95).toColor();

    final icon = switch (kind) {
      MediaKind.screenshot => Icons.crop,
      MediaKind.video => Icons.videocam,
      MediaKind.photo => Icons.photo,
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        color: color,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withOpacity(0.35),
                      Colors.black.withOpacity(0.08),
                    ],
                  ),
                ),
              ),
            ),
            Center(
              child: Icon(
                icon,
                size: 22,
                color: Colors.black.withOpacity(0.35),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
