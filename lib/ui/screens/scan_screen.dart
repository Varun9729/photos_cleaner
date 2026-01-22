import 'dart:async';
import 'package:flutter/material.dart';

import '../../routes.dart';
import '../widgets/ios_card.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  double progress = 0.0;
  String stage = 'Preparing…';
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 250), (_) {
      setState(() {
        progress = (progress + 0.05).clamp(0.0, 1.0);
        if (progress < 0.25)
          stage = 'Fetching selection…';
        else if (progress < 0.55)
          stage = 'Building thumbnails…';
        else if (progress < 0.85)
          stage = 'Finding duplicates…';
        else
          stage = 'Finalizing…';
      });

      if (progress >= 1.0) {
        _t?.cancel();
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            Navigator.pushReplacementNamed(context, Routes.duplicates);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Scanning')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        child: IOSCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stage,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 10),
              Text(
                '$pct%',
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 6),
              const Text(
                'Mock scan. Next step: wire Google Photos Picker and run real analysis.',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
