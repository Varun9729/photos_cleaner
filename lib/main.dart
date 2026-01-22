import 'package:flutter/material.dart';
import 'app.dart';
import 'desktop/window_setup.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupMacOSWindow();
  runApp(const PhotosCleanerApp());
}
