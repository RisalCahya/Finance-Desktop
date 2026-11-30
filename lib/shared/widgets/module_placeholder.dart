import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class ModulePlaceholder extends StatelessWidget {
  final String title;
  final IconData icon;

  const ModulePlaceholder({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: colors.primary, size: 55),
          const SizedBox(height: 18),
          Text(title, style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 8),
          Text(
            'This module is coming soon.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.secondaryText),
          ),
        ],
      ),
    );
  }
}
