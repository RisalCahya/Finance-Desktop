import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../models/project_model.dart';
import '../services/project_service.dart';
import '../widgets/project_card.dart';

class ProjectDetailScreen extends StatefulWidget {
  final PersonalProject project;
  final ProjectService service;

  const ProjectDetailScreen({
    super.key,
    required this.project,
    required this.service,
  });

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  late PersonalProject _project;
  List<ProjectTask> _tasks = const [];
  String? _priorityFilter;
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _project = widget.project;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final project = await widget.service.getProject(_project.id!);
      final tasks = await widget.service.getTasks(
        _project.id!,
        priority: _priorityFilter,
        query: _query,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        if (project != null) {
          _project = project;
        }
        _tasks = tasks;
        _loading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat project: $error')),
        );
      }
    }
  }

  Future<void> _showTaskDialog([ProjectTask? task]) async {
    final titleController = TextEditingController(text: task?.title ?? '');
    final descriptionController = TextEditingController(
      text: task?.description ?? '',
    );
    var status = task?.status ?? TaskStatus.todo;
    var priority = task?.priority ?? TaskPriority.medium;
    DateTime? dueDate = task?.dueDate;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardColor,
          title: Text(task == null ? 'Tambah Task' : 'Edit Task'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Judul task',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    items: TaskStatus.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(TaskStatus.label(value)),
                          ),
                        )
                        .toList(),
                    onChanged: task == null
                        ? (value) {
                            if (value != null) {
                              setDialogState(() => status = value);
                            }
                          }
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: priority,
                    decoration: const InputDecoration(
                      labelText: 'Prioritas',
                      border: OutlineInputBorder(),
                    ),
                    items: TaskPriority.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(TaskPriority.label(value)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => priority = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: dialogContext,
                        initialDate: dueDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) {
                        setDialogState(() => dueDate = date);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      dueDate == null
                          ? 'Pilih due date'
                          : _formatDate(dueDate!),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final id = await widget.service.saveTask(
                    ProjectTask(
                      id: task?.id,
                      projectId: _project.id!,
                      title: titleController.text,
                      description: descriptionController.text,
                      status: status,
                      priority: priority,
                      dueDate: dueDate,
                    ),
                  );
                  if (task != null && status != task.status) {
                    await widget.service.updateTaskStatus(id, status);
                  }
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('Gagal menyimpan task: $error')),
                    );
                  }
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    descriptionController.dispose();
    if (saved == true) {
      await _load();
    }
  }

  Future<void> _showSubtasks(ProjectTask task) async {
    final subtasks = await widget.service.getSubtasks(task.id!);
    if (!mounted) {
      return;
    }
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardColor,
          title: Text(task.title),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        decoration: const InputDecoration(
                          labelText: 'Subtask baru',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        await widget.service.saveSubtask(
                          ProjectSubtask(
                            taskId: task.id!,
                            title: controller.text,
                          ),
                        );
                        controller.clear();
                        subtasks
                          ..clear()
                          ..addAll(
                            await widget.service.getSubtasks(task.id!),
                          );
                        setDialogState(() {});
                      },
                      child: const Text('Tambah'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (subtasks.isEmpty)
                  const Text('Belum ada subtask.')
                else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: subtasks
                          .map(
                            (subtask) => CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: subtask.isCompleted,
                              title: Text(
                                subtask.title,
                                style: TextStyle(
                                  decoration: subtask.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              onChanged: (value) async {
                                await widget.service.setSubtaskCompleted(
                                  subtask.id!,
                                  value ?? false,
                                );
                                subtasks
                                  ..clear()
                                  ..addAll(
                                    await widget.service.getSubtasks(task.id!),
                                  );
                                setDialogState(() {});
                              },
                              secondary: IconButton(
                                onPressed: () async {
                                  await widget.service.deleteSubtask(
                                    subtask.id!,
                                  );
                                  subtasks
                                    ..clear()
                                    ..addAll(
                                      await widget.service.getSubtasks(
                                        task.id!,
                                      ),
                                    );
                                  setDialogState(() {});
                                },
                                icon: const Icon(Icons.close, size: 18),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Selesai'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _deleteProject() async {
    final confirmed = await showDestructiveConfirmation(
      context: context,
      title: 'Hapus project?',
      message: 'Project, seluruh task, dan subtask akan dihapus permanen.',
    );
    if (confirmed) {
      await widget.service.deleteProject(_project.id!);
      if (mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.sidebarColor,
        title: Text(_project.name),
        actions: [
          IconButton(
            onPressed: _deleteProject,
            icon: const Icon(
              Icons.delete_outline,
              color: Color(0xFFE78B8B),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProjectCard(project: _project, onTap: () {}),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: 300,
                        child: TextField(
                          onSubmitted: (value) {
                            _query = value;
                            _load();
                          },
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search),
                            hintText: 'Cari task...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 180,
                        child: DropdownButtonFormField<String?>(
                          initialValue: _priorityFilter,
                          decoration: const InputDecoration(
                            labelText: 'Prioritas',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Semua'),
                            ),
                            ...TaskPriority.values.map(
                              (priority) => DropdownMenuItem(
                                value: priority,
                                child: Text(TaskPriority.label(priority)),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            _priorityFilter = value;
                            _load();
                          },
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _showTaskDialog,
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah Task'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _kanbanBoard(),
                ],
              ),
            ),
    );
  }

  Widget _kanbanBoard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = TaskStatus.values
            .map(
              (status) => SizedBox(
                width: 300,
                child: _KanbanColumn(
                  title: TaskStatus.label(status),
                  tasks: _tasks
                      .where((task) => task.status == status)
                      .toList(),
                  onTaskTap: _showTaskDialog,
                  onSubtasks: _showSubtasks,
                  onStatus: (task, value) async {
                    await widget.service.updateTaskStatus(task.id!, value);
                    await _load();
                  },
                  onDelete: (task) async {
                    final confirmed = await showDestructiveConfirmation(
                      context: context,
                      title: 'Hapus task?',
                      message: 'Task dan seluruh subtask akan dihapus.',
                    );
                    if (confirmed) {
                      await widget.service.deleteTask(task.id!);
                      await _load();
                    }
                  },
                ),
              ),
            )
            .toList();
        if (constraints.maxWidth >= 960) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < columns.length; index++) ...[
                Expanded(child: columns[index]),
                if (index != columns.length - 1) const SizedBox(width: 14),
              ],
            ],
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < columns.length; index++) ...[
                columns[index],
                if (index != columns.length - 1) const SizedBox(width: 14),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  final String title;
  final List<ProjectTask> tasks;
  final void Function(ProjectTask) onTaskTap;
  final void Function(ProjectTask) onSubtasks;
  final void Function(ProjectTask, String) onStatus;
  final void Function(ProjectTask) onDelete;

  const _KanbanColumn({
    required this.title,
    required this.tasks,
    required this.onTaskTap,
    required this.onSubtasks,
    required this.onStatus,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF151A25),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF293143)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                CircleAvatar(
                  radius: 12,
                  backgroundColor: const Color(0xFF293143),
                  child: Text(
                    '${tasks.length}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (tasks.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Belum ada task.',
                style: TextStyle(color: AppTheme.mutedColor),
              ),
            )
          else
            ...tasks.map(
              (task) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF30394B)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => onTaskTap(task),
                            child: Text(
                              task.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'delete') {
                              onDelete(task);
                            } else {
                              onStatus(task, value);
                            }
                          },
                          itemBuilder: (_) => [
                            ...TaskStatus.values.map(
                              (status) => PopupMenuItem(
                                value: status,
                                enabled: status != task.status,
                                child: Text(
                                  'Pindah ke ${TaskStatus.label(status)}',
                                ),
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (task.description != null) ...[
                      const SizedBox(height: 7),
                      Text(
                        task.description!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.mutedColor,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(TaskPriority.label(task.priority)),
                        ),
                        if (task.dueDate != null)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(_formatDate(task.dueDate!)),
                          ),
                        TextButton.icon(
                          onPressed: () => onSubtasks(task),
                          icon: const Icon(Icons.checklist_rounded, size: 17),
                          label: const Text('Subtask'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
