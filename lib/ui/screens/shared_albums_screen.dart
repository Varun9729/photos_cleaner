import 'package:flutter/material.dart';
import '../../photos/photos_bridge.dart';
import 'imported_screen.dart';

class SharedAlbumsScreen extends StatefulWidget {
  const SharedAlbumsScreen({super.key});

  @override
  State<SharedAlbumsScreen> createState() => _SharedAlbumsScreenState();
}

class _SharedAlbumsScreenState extends State<SharedAlbumsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _albums = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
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

      final albums = await PhotosBridge.listAllAlbums();
      setState(() {
        _albums = albums;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shared Albums')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_error != null)
          ? Center(child: Text(_error!))
          : ListView.separated(
              itemCount: _albums.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final a = _albums[i];
                final title = (a['title'] ?? 'Shared Album') as String;
                final id = (a['id'] ?? '') as String;
                final count = (a['estimatedCount'] ?? -1) as int;

                return ListTile(
                  title: Text(title),
                  subtitle: Text(count >= 0 ? '$count items' : 'Items'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ImportedScreen(albumId: id, title: title),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
