class RecentActivityItem {
  final String module;
  final String title;
  final DateTime occurredAt;

  const RecentActivityItem({
    required this.module,
    required this.title,
    required this.occurredAt,
  });
}

class DashboardGoal {
  final String title;
  final int progress;

  const DashboardGoal({required this.title, required this.progress});
}

class DashboardProject {
  final String name;
  final double progress;

  const DashboardProject({required this.name, required this.progress});
}

class DashboardMemory {
  final String title;
  final DateTime memoryDate;
  final String? location;

  const DashboardMemory({
    required this.title,
    required this.memoryDate,
    this.location,
  });
}

class DashboardData {
  final int totalBalance;
  final int monthlyIncome;
  final int monthlyExpense;
  final String? todayJournalTitle;
  final List<DashboardGoal> activeGoals;
  final List<DashboardProject> activeProjects;
  final List<DashboardMemory> recentMemories;
  final List<RecentActivityItem> recentActivities;

  const DashboardData({
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.todayJournalTitle,
    required this.activeGoals,
    required this.activeProjects,
    required this.recentMemories,
    required this.recentActivities,
  });
}
