import 'dart:io';
import 'package:flutter/material.dart';
import 'package:window_size/window_size.dart';

void setupMacOSWindow() {
  if (!Platform.isMacOS) return;

  setWindowTitle('Photos Cleaner');
  setWindowMinSize(const Size(980, 680));
  setWindowMaxSize(const Size(1600, 1100));
  setWindowFrame(const Rect.fromLTWH(100, 100, 1100, 760));
}
