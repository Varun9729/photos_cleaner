import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../photos/photos_bridge.dart';

class AppleAssetThumb extends StatelessWidget {
  const AppleAssetThumb({
    super.key,
    required this.assetId,
    this.size = 160,
    this.borderRadius = 14,
  });

  final String assetId;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: PhotosBridge.fetchThumbnail(assetId: assetId, size: size.toInt()),
      builder: (context, snap) {
        final bytes = snap.data;
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: bytes == null
              ? Container(
                  color: const Color(0xFFF2F2F7),
                  alignment: Alignment.center,
                  child: snap.connectionState == ConnectionState.waiting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.photo_outlined),
                )
              : Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true),
        );
      },
    );
  }
}
