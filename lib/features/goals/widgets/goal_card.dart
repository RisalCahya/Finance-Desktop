import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/goal_model.dart';

class GoalCard extends StatelessWidget {
  final PersonalGoal goal;
  final VoidCallback onTap;

  const GoalCard({super.key, required this.goal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (goal.status) {
      GoalStatus.completed => const Color(0xFF58C9A5),
      GoalStatus.onHold => const Color(0xFFF2B866),
      GoalStatus.inProgress => AppTheme.accentColor,
      _ => AppTheme.mutedColor,
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF293143)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    goal.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${goal.progress}%',
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              goal.description ?? 'Belum ada deskripsi.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.mutedColor),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: goal.progress / 100,
                minHeight: 8,
                backgroundColor: const Color(0xFF30394B),
                color: statusColor,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip(GoalStatus.label(goal.status), statusColor),
                _chip(
                  GoalCategory.label(goal.category),
                  AppTheme.accentColor,
                ),
                if (goal.targetDate != null)
                  _chip(_formatDate(goal.targetDate!), const Color(0xFFC08BEE)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _chip(String text, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text, style: TextStyle(color: color, fontSize: 11)),
  );
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
