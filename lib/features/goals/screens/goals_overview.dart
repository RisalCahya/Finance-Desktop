import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_layout_tokens.dart';
import '../../../shared/widgets/async_state_widgets.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../models/goal_model.dart';
import '../services/goal_service.dart';
import '../widgets/goal_card.dart';
import 'goal_detail_screen.dart';

enum _GoalsView { goals, habits }

class GoalsOverview extends StatefulWidget {
  final GoalService? service;
  final bool startCreating;

  const GoalsOverview({super.key, this.service, this.startCreating = false});

  @override
  State<GoalsOverview> createState() => _GoalsOverviewState();
}

class _GoalsOverviewState extends State<GoalsOverview> {
  late final GoalService _service;
  final _searchController = TextEditingController();
  _GoalsView _view = _GoalsView.goals;
  String? _statusFilter;
  List<PersonalGoal> _goals = const [];
  List<Habit> _habits = const [];
  final Map<int, bool> _habitToday = {};
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? GoalService.instance;
    _load().then((_) {
      if (mounted && widget.startCreating) {
        _showGoalDialog();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final goals = await _service.getGoals(
        status: _statusFilter,
        query: _searchController.text,
      );
      final habits = await _service.getHabits();
      final today = DateTime.now();
      final logged = <int, bool>{};
      for (final habit in habits) {
        if (habit.id != null) {
          logged[habit.id!] = await _service.isHabitLogged(habit.id!, today);
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _goals = goals;
        _habits = habits;
        _habitToday
          ..clear()
          ..addAll(logged);
        _loading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _loading = false;
        });
      }
    }
  }

  Future<void> _showGoalDialog() async {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    var category = GoalCategory.personal;
    var status = GoalStatus.notStarted;
    var progress = 0.0;
    DateTime? targetDate;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tambah Goal'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Judul',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(),
                    ),
                    items: GoalCategory.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(GoalCategory.label(value)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => category = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    items: GoalStatus.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(GoalStatus.label(value)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => status = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: dialogContext,
                        initialDate: targetDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) {
                        setDialogState(() => targetDate = date);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      targetDate == null
                          ? 'Target date'
                          : _formatDate(targetDate!),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('Progress ${progress.round()}%'),
                  Slider(
                    value: progress,
                    min: 0,
                    max: 100,
                    divisions: 20,
                    onChanged: (value) =>
                        setDialogState(() => progress = value),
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
                  await _service.saveGoal(
                    PersonalGoal(
                      title: titleController.text,
                      description: descriptionController.text,
                      category: category,
                      targetDate: targetDate,
                      status: status,
                      progress: progress.round(),
                    ),
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('Gagal menyimpan goal: $error')),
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

  Future<void> _showHabitDialog([Habit? habit]) async {
    final titleController = TextEditingController(text: habit?.title ?? '');
    final descriptionController = TextEditingController(
      text: habit?.description ?? '',
    );
    int? goalId = habit?.goalId;
    var active = habit?.isActive ?? true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(habit == null ? 'Tambah Habit' : 'Edit Habit'),
          content: SizedBox(
            width: 430,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Judul',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: goalId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Terkait goal',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Tidak terkait'),
                    ),
                    ..._goals.map(
                      (goal) => DropdownMenuItem(
                        value: goal.id,
                        child: Text(goal.title),
                      ),
                    ),
                  ],
                  onChanged: (value) => setDialogState(() => goalId = value),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: active,
                  onChanged: (value) => setDialogState(() => active = value),
                  title: const Text('Aktif'),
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
              onPressed: () async {
                try {
                  await _service.saveHabit(
                    Habit(
                      id: habit?.id,
                      goalId: goalId,
                      title: titleController.text,
                      description: descriptionController.text,
                      isActive: active,
                    ),
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('Gagal menyimpan habit: $error')),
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final colors = AppColors.of(context);
              final action = FilledButton.icon(
                onPressed: _view == _GoalsView.goals
                    ? _showGoalDialog
                    : _showHabitDialog,
                icon: const Icon(Icons.add),
                label: Text(
                  _view == _GoalsView.goals ? 'Tambah Goal' : 'Tambah Habit',
                ),
              );
              final title = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Goals',
                    style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Bangun progress dan kebiasaan yang konsisten.',
                    style: TextStyle(color: colors.secondaryText),
                  ),
                ],
              );
              if (constraints.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, const SizedBox(height: 14), action],
                );
              }
              return Row(children: [Expanded(child: title), action]);
            },
          ),
          const SizedBox(height: 20),
          SegmentedButton<_GoalsView>(
            segments: const [
              ButtonSegment(
                value: _GoalsView.goals,
                icon: Icon(Icons.flag_outlined),
                label: Text('Goals'),
              ),
              ButtonSegment(
                value: _GoalsView.habits,
                icon: Icon(Icons.repeat_rounded),
                label: Text('Habits'),
              ),
            ],
            selected: {_view},
            onSelectionChanged: (value) =>
                setState(() => _view = value.first),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const SizedBox(
              height: 180,
              child: AppLoadingState(message: 'Memuat goals...'),
            )
          else if (_error != null)
            AppErrorState(
              message: 'Goals gagal dimuat',
              error: _error,
              onRetry: _load,
            )
          else if (_view == _GoalsView.goals)
            _goalsView()
          else
            _habitsView(),
        ],
      ),
    );
  }

  Widget _goalsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: 320,
              child: TextField(
                controller: _searchController,
                onSubmitted: (_) => _load(),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Cari goal...',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String?>(
                initialValue: _statusFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Semua status'),
                  ),
                  ...GoalStatus.values.map(
                    (status) => DropdownMenuItem(
                      value: status,
                      child: Text(GoalStatus.label(status)),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _statusFilter = value);
                  _load();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_goals.isEmpty)
          const AppEmptyState(
            icon: Icons.flag_outlined,
            title: 'Belum ada goal',
            description: 'Tetapkan target dan catat progressmu dari sini.',
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 800 ? 2 : 1;
              final width =
                  (constraints.maxWidth - 14 * (columns - 1)) / columns;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: _goals
                    .map(
                      (goal) => SizedBox(
                        width: width,
                        child: GoalCard(
                          goal: goal,
                          onTap: () async {
                            await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => GoalDetailScreen(
                                  goal: goal,
                                  service: _service,
                                ),
                              ),
                            );
                            if (mounted) {
                              await _load();
                            }
                          },
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }

  Widget _habitsView() {
    final colors = AppColors.of(context);
    if (_habits.isEmpty) {
      return const AppEmptyState(
        icon: Icons.repeat_rounded,
        title: 'Belum ada habit',
        description: 'Tambahkan kebiasaan harian dan tandai aktivitas hari ini.',
      );
    }
    return Column(
      children: _habits
          .map(
            (habit) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadii.cardRadius,
                border: Border.all(color: colors.border),
                boxShadow: AppShadows.card,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: habit.isActive
                                ? null
                                : colors.secondaryText,
                          ),
                        ),
                        if (habit.description != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            habit.description!,
                            style: TextStyle(
                              color: colors.secondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!habit.isActive)
                    const Chip(label: Text('Paused'))
                  else
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        await _service.toggleHabitLog(
                          habitId: habit.id!,
                          date: DateTime.now(),
                        );
                        await _load();
                      },
                      icon: Icon(
                        _habitToday[habit.id] == true
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                      ),
                      label: Text(
                        _habitToday[habit.id] == true
                            ? 'Selesai hari ini'
                            : 'Tandai hari ini',
                      ),
                    ),
                  PopupMenuButton<String>(
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Hapus')),
                    ],
                    onSelected: (value) async {
                      if (value == 'edit') {
                        await _showHabitDialog(habit);
                      } else {
                        final confirmed = await showDestructiveConfirmation(
                          context: context,
                          title: 'Hapus habit?',
                          message:
                              'Habit dan seluruh riwayat hariannya akan dihapus.',
                        );
                        if (confirmed) {
                          await _service.deleteHabit(habit.id!);
                          await _load();
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
