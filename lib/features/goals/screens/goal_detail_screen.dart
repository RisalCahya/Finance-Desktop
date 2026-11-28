import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../models/goal_model.dart';
import '../services/goal_service.dart';
import '../widgets/goal_card.dart';

class GoalDetailScreen extends StatefulWidget {
  final PersonalGoal goal;
  final GoalService service;

  const GoalDetailScreen({
    super.key,
    required this.goal,
    required this.service,
  });

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  late PersonalGoal _goal;
  List<GoalMilestone> _milestones = const [];
  List<GoalProgressEntry> _history = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _goal = widget.goal;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait<dynamic>([
        widget.service.getGoal(_goal.id!),
        widget.service.getMilestones(_goal.id!),
        widget.service.getProgressHistory(_goal.id!),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _goal = results[0] as PersonalGoal;
        _milestones = results[1] as List<GoalMilestone>;
        _history = results[2] as List<GoalProgressEntry>;
        _loading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat detail goal: $error')),
        );
      }
    }
  }

  Future<void> _updateProgress() async {
    var progress = _goal.progress.toDouble();
    final noteController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardColor,
          title: const Text('Perbarui Progress'),
          content: SizedBox(
            width: 430,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${progress.round()}%',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Slider(
                  value: progress,
                  min: 0,
                  max: 100,
                  divisions: 20,
                  label: '${progress.round()}%',
                  onChanged: (value) => setDialogState(() => progress = value),
                ),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Catatan pencapaian',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (result == true) {
      await widget.service.updateProgress(
        _goal.id!,
        progress.round(),
        note: noteController.text,
      );
      await _load();
    }
    noteController.dispose();
  }

  Future<void> _addMilestone() async {
    final controller = TextEditingController();
    DateTime? dueDate;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardColor,
          title: const Text('Tambah Milestone'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Judul milestone',
                  border: OutlineInputBorder(),
                ),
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
                  dueDate == null ? 'Tanggal target' : _formatDate(dueDate!),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      try {
        await widget.service.saveMilestone(
          GoalMilestone(
            goalId: _goal.id!,
            title: controller.text,
            dueDate: dueDate,
          ),
        );
        await _load();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menambah milestone: $error')),
          );
        }
      }
    }
    controller.dispose();
  }

  Future<void> _delete() async {
    final confirmed = await showDestructiveConfirmation(
      context: context,
      title: 'Hapus goal?',
      message: 'Goal, milestone, dan progress history akan dihapus. Habit tetap disimpan.',
    );
    if (!confirmed) {
      return;
    }
    await widget.service.deleteGoal(_goal.id!);
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.sidebarColor,
        title: const Text('Detail Goal'),
        actions: [
          IconButton(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline, color: Color(0xFFE78B8B)),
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
                  GoalCard(goal: _goal, onTap: () {}),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: _updateProgress,
                      icon: const Icon(Icons.show_chart_rounded),
                      label: const Text('Perbarui Progress'),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Milestones',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _addMilestone,
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_milestones.isEmpty)
                    const Text(
                      'Belum ada milestone.',
                      style: TextStyle(color: AppTheme.mutedColor),
                    )
                  else
                    ..._milestones.map(
                      (milestone) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.cardColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF293143)),
                        ),
                        child: CheckboxListTile(
                          value: milestone.isCompleted,
                          title: Text(
                            milestone.title,
                            style: TextStyle(
                              decoration: milestone.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: milestone.dueDate == null
                              ? null
                              : Text(_formatDate(milestone.dueDate!)),
                          onChanged: (value) async {
                            await widget.service.setMilestoneCompleted(
                              milestone.id!,
                              value ?? false,
                            );
                            await _load();
                          },
                          secondary: IconButton(
                            tooltip: 'Hapus milestone',
                            onPressed: () async {
                              await widget.service.deleteMilestone(
                                milestone.id!,
                              );
                              await _load();
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 28),
                  const Text(
                    'Riwayat Progress',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  if (_history.isEmpty)
                    const Text(
                      'Belum ada riwayat.',
                      style: TextStyle(color: AppTheme.mutedColor),
                    )
                  else
                    ..._history.map(
                      (entry) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.accentColor.withValues(
                            alpha: 0.15,
                          ),
                          child: Text('${entry.progress}%'),
                        ),
                        title: Text(entry.note ?? 'Progress diperbarui'),
                        subtitle: Text(_formatDateTime(entry.achievedAt)),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

String _formatDateTime(DateTime date) =>
    '${_formatDate(date)} '
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';
