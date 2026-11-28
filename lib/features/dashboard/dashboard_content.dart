import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class DashboardContent extends StatelessWidget {
  const DashboardContent({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Good morning, Risal 👋',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Here is your personal space overview.',
                      style: TextStyle(color: AppTheme.mutedColor),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 16),
              Icon(
                Icons.notifications_none_rounded,
                color: AppTheme.mutedColor,
                size: 27,
              ),
            ],
          ),

          const SizedBox(height: 35),

          const Text(
            'YOUR OVERVIEW',
            style: TextStyle(
              color: AppTheme.mutedColor,
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          // SUMMARY CARDS
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = (constraints.maxWidth - 24) / 2;

              return Wrap(
                spacing: 24,
                runSpacing: 20,
                children: [
                  SummaryCard(
                    width: cardWidth,
                    title: 'Monthly Expenses',
                    value: 'Rp 0',
                    subtitle: 'Total this month',
                    icon: Icons.wallet_rounded,
                    color: const Color(0xFF7C9CFF),
                  ),
                  SummaryCard(
                    width: cardWidth,
                    title: 'Active Goals',
                    value: '0',
                    subtitle: 'Goals in progress',
                    icon: Icons.flag_rounded,
                    color: const Color(0xFF58C9A5),
                  ),
                  SummaryCard(
                    width: cardWidth,
                    title: 'Personal Projects',
                    value: '0',
                    subtitle: 'Projects ongoing',
                    icon: Icons.terminal_rounded,
                    color: const Color(0xFFE7AC68),
                  ),
                  SummaryCard(
                    width: cardWidth,
                    title: 'Journal Entries',
                    value: '0',
                    subtitle: 'Memories recorded',
                    icon: Icons.menu_book_rounded,
                    color: const Color(0xFFC08BEE),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 35),

          const Text(
            'PERSONAL SPACE',
            style: TextStyle(
              color: AppTheme.mutedColor,
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          // WELCOME CARD
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFF293A60), Color(0xFF202B43)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFFB8C9FF),
                  size: 28,
                ),
                SizedBox(height: 16),
                Text(
                  'Your life, your space.',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'A personal place to organize your finances, '
                  'memories, goals, and everyday experiences.',
                  style: TextStyle(color: Color(0xFFBBC6DE), height: 1.6),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'RECENT ACTIVITY',
            style: TextStyle(
              color: AppTheme.mutedColor,
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  color: AppTheme.mutedColor,
                  size: 22,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No activity recorded yet.',
                    style: TextStyle(color: AppTheme.mutedColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SummaryCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const SummaryCard({
    super.key,
    required this.width,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF293143)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 17),
          Text(
            title,
            style: const TextStyle(color: AppTheme.mutedColor, fontSize: 12),
          ),
          const SizedBox(height: 7),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(color: AppTheme.mutedColor, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
