import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:photos_cleaner/routes.dart';
import 'package:photos_cleaner/ui/screens/delete_plan_screen.dart';
import '../../photos/photos_bridge.dart';

class ImportedScreen extends StatefulWidget {
  final String albumId;
  final String title;
  const ImportedScreen({super.key, required this.albumId, required this.title});

  @override
  State<ImportedScreen> createState() => _ImportedScreenState();
}

class _ImportedScreenState extends State<ImportedScreen> {
  bool _loading = true;
  bool _analyzing = false;

  String? _error;
  final Set<String> _selectedIds = {};

  List<Map<String, dynamic>> _assets = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final ok = await PhotosBridge.requestAuthorization();
      if (!ok) {
        setState(() {
          _loading = false;
          _error = 'Photos permission not granted.';
        });
        return;
      }

      final assets = await PhotosBridge.fetchAssetsInAlbum(
        albumId: widget.albumId,
        offset: 0,
        limit: 2000,
      );
      setState(() {
        _assets = assets;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Failed: $e';
      });
    }
  }

  Future<void> _analyzeSimilar() async {
    final idsToAnalyze = _selectedIds.isNotEmpty
        ? _selectedIds.toList()
        : _assets.map((e) => e['id'] as String).toList();

    // Fetch hashes
    final hashById = <String, BigInt>{};
    for (final id in idsToAnalyze) {
      final hex = await PhotosBridge.fetchPerceptualHashHex(assetId: id);
      if (hex != null && hex.trim().isNotEmpty) {
        try {
          hashById[id] = PhotosBridge.parseHex64(hex);
        } catch (e) {
          debugPrint("hash parse failed for $id hex=$hex err=$e");
        }
      }
    }

    final idList = hashById.keys.toList();
    if (idList.length < 2) {
      _showSnack("Not enough items with hashes to compare.");
      return;
    }

    // Dist stats (debug)
    var minDist = 999;
    var maxDist = -1;
    var sum = 0;
    var n = 0;

    for (var i = 0; i < idList.length; i++) {
      for (var j = i + 1; j < idList.length; j++) {
        final a = idList[i];
        final b = idList[j];
        final dist = hamming64BigInt(hashById[a]!, hashById[b]!);
        if (dist < minDist) minDist = dist;
        if (dist > maxDist) maxDist = dist;
        sum += dist;
        n++;
      }
    }
    debugPrint(
      "dist stats: min=$minDist max=$maxDist avg=${(sum / n).toStringAsFixed(2)}",
    );

    // IMPORTANT: start looser, then tighten
    // If your minDist is like 20+, your hash algo isn’t good enough for “similar”
    var threshold = 18; // start here. adjust after seeing stats.

    final dsu = DSU();

    for (var i = 0; i < idList.length; i++) {
      for (var j = i + 1; j < idList.length; j++) {
        final a = idList[i];
        final b = idList[j];
        final dist = hamming64BigInt(hashById[a]!, hashById[b]!);
        if (dist <= threshold) {
          dsu.union(a, b);
        }
      }
    }

    // Build groups as actual asset maps (so Plan screen can show thumbs)
    final byId = <String, Map<String, dynamic>>{
      for (final a in _assets) a['id'] as String: a,
    };

    final groupsMap = <String, List<Map<String, dynamic>>>{};
    for (final id in idList) {
      final root = dsu.find(id);
      final item = byId[id];
      if (item != null) {
        (groupsMap[root] ??= []).add(item);
      }
    }

    final groups = await PhotosBridge.findSimilarGroups(
      assetIds: idsToAnalyze,
      threshold: 0.22,
    );
    if (groups.isEmpty) {
      _showSnack("No similar groups found (try increasing threshold).");
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DeletePlanScreen(
          albumId: widget.albumId,
          title: widget.title,
          groups: groups,
          selectedPassedFromPrevScreen:
              idsToAnalyze.length, // List<List<String>>
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.title} (${_assets.length})'),
        actions: [
          Center(child: Text(' ${_selectedIds.length} selected ')),
          IconButton(
            tooltip: 'Select all',
            icon: const Icon(Icons.select_all),
            onPressed: () {
              setState(() {
                _selectedIds
                  ..clear()
                  ..addAll(_assets.map((e) => e['id'] as String));
              });
            },
          ),
          IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.clear),
            onPressed: () => setState(_selectedIds.clear),
          ),
          IconButton(
            tooltip: 'Analyze',
            icon: const Icon(Icons.auto_awesome),
            onPressed: _analyzeSimilar,
          ),
        ],
      ),

      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_error != null)
          ? Center(child: Text(_error!))
          : Padding(
              padding: const EdgeInsets.all(14),
              child: GridView.builder(
                itemCount: _assets.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemBuilder: (context, i) {
                  final item = _assets[i];
                  final id = item['id'] as String;
                  final selected = _selectedIds.contains(id);

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (selected) {
                          _selectedIds.remove(id);
                        } else {
                          _selectedIds.add(id);
                        }
                      });
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _Thumb(assetId: id),

                        if (selected)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(width: 3),
                              ),
                            ),
                          ),

                        if (selected)
                          const Positioned(
                            top: 8,
                            right: 8,
                            child: Icon(Icons.check_circle, size: 22),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.assetId});

  final String assetId;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: PhotosBridge.fetchThumbnail(assetId: assetId, size: 400),
      builder: (context, snap) {
        final bytes = snap.data;
        return ClipRRect(
          borderRadius: BorderRadius.circular(5),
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

int hamming64BigInt(BigInt a, BigInt b) {
  var x = a ^ b;
  var count = 0;
  while (x != BigInt.zero) {
    x &= (x - BigInt.one);
    count++;
  }
  return count;
}

class DSU {
  final Map<String, String> parent = {};
  String find(String x) {
    parent.putIfAbsent(x, () => x);
    if (parent[x] == x) return x;
    parent[x] = find(parent[x]!);
    return parent[x]!;
  }

  void union(String a, String b) {
    final ra = find(a);
    final rb = find(b);
    if (ra != rb) parent[rb] = ra;
  }
}
