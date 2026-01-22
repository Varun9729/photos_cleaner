import 'dart:typed_data';
import 'package:flutter/services.dart';

class PhotosBridge {
  static const _ch = MethodChannel('photos_cleaner/photos');
  final hashes = <String, int>{};

  static Future<bool> requestAuthorization() async {
    final ok = await _ch.invokeMethod<bool>('requestAuthorization');
    return ok ?? false;
  }

  static Future<List<Map<String, dynamic>>> fetchAssets({
    int offset = 0,
    int limit = 200,
  }) async {
    final res = await _ch.invokeMethod<List<dynamic>>('fetchAssets', {
      'offset': offset,
      'limit': limit,
    });
    return (res ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<Uint8List?> fetchThumbnail({
    required String assetId,
    int size = 220,
  }) async {
    final bytes = await _ch.invokeMethod<Uint8List>('fetchThumbnail', {
      'assetId': assetId,
      'size': size,
    });
    return bytes;
  }

  static Future<List<Map<String, dynamic>>> listSharedAlbums() async {
    final res = await _ch.invokeMethod<List<dynamic>>('listSharedAlbums');
    return (res ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<List<Map<String, dynamic>>> listAllAlbums() async {
    final res = await _ch.invokeMethod<List<dynamic>>('listAllAlbums');
    return (res ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<List<Map<String, dynamic>>> listUserAlbums() async {
    final res = await _ch.invokeMethod<List<dynamic>>('listUserAlbums');
    return (res ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<String?> fetchPerceptualHashHex({
    required String assetId,
  }) async {
    final res = await _ch.invokeMethod<String>('fetchPerceptualHash', {
      'assetId': assetId,
    });

    return res;
  }

  static BigInt parseHex64(String hex) {
    final cleaned = hex.trim().toLowerCase().replaceAll('0x', '');
    return BigInt.parse(cleaned, radix: 16);
  }

  static Future<List<List<String>>> findSimilarGroups({
    required List<String> assetIds,
    double threshold = 0.28,
  }) async {
    final res = await _ch.invokeMethod('findSimilarGroups', {
      'assetIds': assetIds,
      'threshold': threshold,
    });

    final list = (res as List).map((g) => (g as List).cast<String>()).toList();
    return list;
  }

  static Future<List<Map<String, dynamic>>> fetchAssetInfo(
    List<String> assetIds,
  ) async {
    final res = await _ch.invokeMethod<List<dynamic>>('fetchAssetInfo', {
      'assetIds': assetIds,
    });
    return (res ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<List<Map<String, dynamic>>> fetchAssetsInAlbum({
    required String albumId,
    int offset = 0,
    int limit = 200,
  }) async {
    final res = await _ch.invokeMethod<List<dynamic>>('fetchAssetsInAlbum', {
      'albumId': albumId,
      'offset': offset,
      'limit': limit,
    });
    return (res ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}
