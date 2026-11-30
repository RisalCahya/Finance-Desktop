import 'package:flutter/material.dart';

import 'features/finance/finance_overview.dart';
import 'core/theme/app_theme.dart';
import 'features/dashboard/dashboard_content.dart';
import 'features/dashboard/services/dashboard_service.dart';
import 'features/journal/screens/journal_overview.dart';
import 'features/memories/screens/memories_overview.dart';
import 'features/goals/screens/goals_overview.dart';
import 'features/projects/screens/projects_overview.dart';
import 'features/settings/screens/settings_screen.dart';
import 'shared/widgets/module_placeholder.dart';
import 'shared/widgets/sidebar.dart';

void main() {
  runApp(const MyPersonalSpace());
}

class MyPersonalSpace extends StatelessWidget {
  final DashboardService? dashboardService;

  const MyPersonalSpace({super.key, this.dashboardService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My Personal Space',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: MainDashboard(dashboardService: dashboardService),
    );
  }
}

class MainDashboard extends StatefulWidget {
  final DashboardService? dashboardService;

  const MainDashboard({super.key, this.dashboardService});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int selectedIndex = 0;
  int? _pendingQuickCreateIndex;

  final List<String> menuItems = [
    'Overview',
    'Finance',
    'Journal',
    'Memories',
    'Goals',
    'Projects',
    'Travel',
    'Settings',
  ];

  final List<IconData> menuIcons = [
    Icons.dashboard_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.book_rounded,
    Icons.photo_library_rounded,
    Icons.flag_rounded,
    Icons.code_rounded,
    Icons.flight_rounded,
    Icons.settings_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Row(
        children: [
          AppSidebar(
            selectedIndex: selectedIndex,
            menuItems: menuItems,
            menuIcons: menuIcons,
            onItemSelected: (index) {
              setState(() {
                selectedIndex = index;
                _pendingQuickCreateIndex = null;
              });
            },
          ),

          Expanded(
            child: selectedIndex == 0
                ? DashboardContent(
                    service: widget.dashboardService,
                    onNavigate: (index) => setState(() {
                      selectedIndex = index;
                      _pendingQuickCreateIndex = null;
                    }),
                    onQuickCreate: (index) => setState(() {
                      selectedIndex = index;
                      _pendingQuickCreateIndex = index;
                    }),
                  )
                : selectedIndex == 1
                ? const FinanceOverview()
                : selectedIndex == 2
                ? JournalOverview(startCreating: _pendingQuickCreateIndex == 2)
                : selectedIndex == 3
                ? MemoriesOverview(startCreating: _pendingQuickCreateIndex == 3)
                : selectedIndex == 4
                ? GoalsOverview(startCreating: _pendingQuickCreateIndex == 4)
                : selectedIndex == 5
                ? ProjectsOverview(startCreating: _pendingQuickCreateIndex == 5)
                : selectedIndex == 7
                ? const SettingsScreen()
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
