import 'package:flutter/material.dart';
import '../providers/level_provider.dart';

class LevelBadge extends StatelessWidget {
  final int level;
  final bool small;

  const LevelBadge({super.key, required this.level, this.small = false});

  @override
  Widget build(BuildContext context) {
    final color = Color(levelColors[level] ?? 0xFF2196F3);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 5 : 7,
        vertical: small ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'L$level',
        style: TextStyle(
          color: Colors.white,
          fontSize: small ? 10 : 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
