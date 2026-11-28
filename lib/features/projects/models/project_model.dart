class TaskStatus {
  static const todo = 'todo';
  static const inProgress = 'in_progress';
  static const done = 'done';
  static const values = [todo, inProgress, done];

  static String label(String value) {
    return switch (value) {
      todo => 'To Do',
      inProgress => 'In Progress',
      done => 'Done',
      _ => value,
    };
  }
}

class TaskPriority {
  static const low = 'low';
  static const medium = 'medium';
  static const high = 'high';
  static const values = [low, medium, high];

  static String label(String value) {
    return switch (value) {
      low => 'Low',
      medium => 'Medium',
      high => 'High',
      _ => value,
    };
  }
}

class PersonalProject {
  final int? id;
  final String name;
  final String? description;
  final String category;
  final DateTime startDate;
  final DateTime? deadline;
  final int taskCount;
  final int completedTaskCount;

  const PersonalProject({
    this.id,
    required this.name,
    this.description,
    required this.category,
    required this.startDate,
    this.deadline,
    this.taskCount = 0,
    this.completedTaskCount = 0,
  });

  double get progress =>
      taskCount == 0 ? 0 : completedTaskCount / taskCount * 100;

  factory PersonalProject.fromMap(Map<String, Object?> map) {
    return PersonalProject(
      id: map['id'] as int,
      name: map['name'] as String,
      description: map['description'] as String?,
      category: map['category'] as String,
      startDate: DateTime.parse(map['start_date'] as String),
      deadline: map['deadline'] == null
          ? null
          : DateTime.parse(map['deadline'] as String),
      taskCount: (map['task_count'] as int?) ?? 0,
      completedTaskCount: (map['completed_task_count'] as int?) ?? 0,
    );
  }
}

class ProjectTask {
  final int? id;
  final int projectId;
  final String title;
  final String? description;
  final String status;
  final String priority;
  final DateTime? dueDate;
  final int sortOrder;

  const ProjectTask({
    this.id,
    required this.projectId,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.dueDate,
    this.sortOrder = 0,
  });

  factory ProjectTask.fromMap(Map<String, Object?> map) {
    return ProjectTask(
      id: map['id'] as int,
      projectId: map['project_id'] as int,
      title: map['title'] as String,
      description: map['description'] as String?,
      status: map['status'] as String,
      priority: map['priority'] as String,
      dueDate: map['due_date'] == null
          ? null
          : DateTime.parse(map['due_date'] as String),
      sortOrder: map['sort_order'] as int,
    );
  }
}

class ProjectSubtask {
  final int? id;
  final int taskId;
  final String title;
  final bool isCompleted;
  final int sortOrder;

  const ProjectSubtask({
    this.id,
    required this.taskId,
    required this.title,
    this.isCompleted = false,
    this.sortOrder = 0,
  });

  factory ProjectSubtask.fromMap(Map<String, Object?> map) {
    return ProjectSubtask(
      id: map['id'] as int,
      taskId: map['task_id'] as int,
      title: map['title'] as String,
      isCompleted: (map['is_completed'] as int) == 1,
      sortOrder: map['sort_order'] as int,
    );
  }
}
