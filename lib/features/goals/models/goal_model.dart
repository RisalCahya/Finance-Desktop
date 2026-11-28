class GoalStatus {
  static const notStarted = 'not_started';
  static const inProgress = 'in_progress';
  static const completed = 'completed';
  static const onHold = 'on_hold';
  static const values = [notStarted, inProgress, completed, onHold];

  static String label(String value) {
    return switch (value) {
      notStarted => 'Not Started',
      inProgress => 'In Progress',
      completed => 'Completed',
      onHold => 'On Hold',
      _ => value,
    };
  }
}

class GoalCategory {
  static const personal = 'personal';
  static const health = 'health';
  static const career = 'career';
  static const finance = 'finance';
  static const learning = 'learning';
  static const other = 'other';
  static const values = [
    personal,
    health,
    career,
    finance,
    learning,
    other,
  ];

  static String label(String value) {
    return switch (value) {
      personal => 'Personal',
      health => 'Health',
      career => 'Career',
      finance => 'Finance',
      learning => 'Learning',
      other => 'Other',
      _ => value,
    };
  }
}

class PersonalGoal {
  final int? id;
  final String title;
  final String? description;
  final String category;
  final DateTime? targetDate;
  final String status;
  final int progress;

  const PersonalGoal({
    this.id,
    required this.title,
    this.description,
    required this.category,
    this.targetDate,
    required this.status,
    required this.progress,
  });

  factory PersonalGoal.fromMap(Map<String, Object?> map) {
    return PersonalGoal(
      id: map['id'] as int,
      title: map['title'] as String,
      description: map['description'] as String?,
      category: map['category'] as String,
      targetDate: map['target_date'] == null
          ? null
          : DateTime.parse(map['target_date'] as String),
      status: map['status'] as String,
      progress: map['progress'] as int,
    );
  }
}

class GoalMilestone {
  final int? id;
  final int goalId;
  final String title;
  final DateTime? dueDate;
  final bool isCompleted;
  final DateTime? completedAt;
  final int sortOrder;

  const GoalMilestone({
    this.id,
    required this.goalId,
    required this.title,
    this.dueDate,
    this.isCompleted = false,
    this.completedAt,
    this.sortOrder = 0,
  });

  factory GoalMilestone.fromMap(Map<String, Object?> map) {
    return GoalMilestone(
      id: map['id'] as int,
      goalId: map['goal_id'] as int,
      title: map['title'] as String,
      dueDate: map['due_date'] == null
          ? null
          : DateTime.parse(map['due_date'] as String),
      isCompleted: (map['is_completed'] as int) == 1,
      completedAt: map['completed_at'] == null
          ? null
          : DateTime.parse(map['completed_at'] as String),
      sortOrder: map['sort_order'] as int,
    );
  }
}

class GoalProgressEntry {
  final int id;
  final int goalId;
  final int progress;
  final String? note;
  final DateTime achievedAt;

  const GoalProgressEntry({
    required this.id,
    required this.goalId,
    required this.progress,
    this.note,
    required this.achievedAt,
  });

  factory GoalProgressEntry.fromMap(Map<String, Object?> map) {
    return GoalProgressEntry(
      id: map['id'] as int,
      goalId: map['goal_id'] as int,
      progress: map['progress'] as int,
      note: map['note'] as String?,
      achievedAt: DateTime.parse(map['achieved_at'] as String),
    );
  }
}

class Habit {
  final int? id;
  final int? goalId;
  final String title;
  final String? description;
  final bool isActive;

  const Habit({
    this.id,
    this.goalId,
    required this.title,
    this.description,
    this.isActive = true,
  });

  factory Habit.fromMap(Map<String, Object?> map) {
    return Habit(
      id: map['id'] as int,
      goalId: map['goal_id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String?,
      isActive: (map['is_active'] as int) == 1,
    );
  }
}

class HabitLog {
  final int? id;
  final int habitId;
  final DateTime date;
  final String? note;

  const HabitLog({
    this.id,
    required this.habitId,
    required this.date,
    this.note,
  });

  factory HabitLog.fromMap(Map<String, Object?> map) {
    return HabitLog(
      id: map['id'] as int,
      habitId: map['habit_id'] as int,
      date: DateTime.parse(map['log_date'] as String),
      note: map['note'] as String?,
    );
  }
}
