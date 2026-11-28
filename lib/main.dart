import 'package:flutter/material.dart';

import 'features/finance/finance_overview.dart';
import 'core/theme/app_theme.dart';
import 'features/dashboard/dashboard_content.dart';
import 'features/journal/screens/journal_overview.dart';
import 'shared/widgets/module_placeholder.dart';
import 'shared/widgets/sidebar.dart';

void main() {
  runApp(const MyPersonalSpace());
}

class MyPersonalSpace extends StatelessWidget {
  const MyPersonalSpace({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My Personal Space',
      theme: AppTheme.darkTheme,
      home: const MainDashboard(),
    );
  }
}

class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int selectedIndex = 0;

  final List<String> menuItems = [
    'Overview',
    'Finance',
    'Journal',
    'Memories',
    'Goals',
    'Projects',
    'Travel',
  ];

  final List<IconData> menuIcons = [
    Icons.dashboard_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.book_rounded,
    Icons.photo_library_rounded,
    Icons.flag_rounded,
    Icons.code_rounded,
    Icons.flight_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // SIDEBAR
          AppSidebar(
            selectedIndex: selectedIndex,
            menuItems: menuItems,
            menuIcons: menuIcons,
            onItemSelected: (index) {
              setState(() {
                selectedIndex = index;
              });
            },
          ),

          // MAIN CONTENT
          Expanded(
            child: selectedIndex == 0
                ? const DashboardContent()
                : selectedIndex == 1
                ? const FinanceOverview()
                : selectedIndex == 2
                ? const JournalOverview()
                : ModulePlaceholder(
                    title: menuItems[selectedIndex],
                    icon: menuIcons[selectedIndex],
                  ),
          ),
        ],
      ),
    );
  }
}
