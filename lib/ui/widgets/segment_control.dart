import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class SegmentedControl extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final int value; // 0 = All, 1 = Screenshots
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return CupertinoSlidingSegmentedControl<int>(
      groupValue: value,
      thumbColor: Colors.white,
      backgroundColor: const Color(0xFFE5E5EA),
      children: const <int, Widget>{
        0: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text('All'),
        ),
        1: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text('Screenshots'),
        ),
      },
      onValueChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
