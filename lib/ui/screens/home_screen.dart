import 'package:flutter/material.dart';
import 'shared_albums_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SharedAlbumsScreen()),
            );
          },
          child: const Text('Shared Albums'),
        ),
      ),
    );
  }
}
