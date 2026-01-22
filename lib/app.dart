import 'package:flutter/material.dart';
import 'routes.dart';
import 'ui/theme/ios_theme.dart';

import 'ui/screens/home_screen.dart';
import 'ui/screens/scan_screen.dart';
import 'ui/screens/duplicates_screen.dart';
import 'ui/screens/review_screen.dart';
import 'ui/screens/handoff_screen.dart';

class PhotosCleanerApp extends StatelessWidget {
  const PhotosCleanerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Photos Cleaner',
      debugShowCheckedModeBanner: false,
      theme: iosTheme(),
      initialRoute: Routes.home,
      routes: {
        Routes.home: (_) => const HomeScreen(),
        Routes.scan: (_) => const ScanScreen(),
        Routes.duplicates: (_) => const DuplicatesScreen(),
        Routes.review: (_) => const ReviewScreen(),
        Routes.handoff: (_) => const HandoffScreen(),
      },
    );
  }
}
