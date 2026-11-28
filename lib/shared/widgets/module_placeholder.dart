import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class ModulePlaceholder extends StatelessWidget {
  final String title;
  final IconData icon;

  const ModulePlaceholder({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppTheme.accentColor, size: 55),
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'This module is coming soon.',
            style: TextStyle(color: AppTheme.mutedColor),
          ),
        ],
      ),
    );
  }
}
