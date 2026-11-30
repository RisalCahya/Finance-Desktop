import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_layout_tokens.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../shared/widgets/async_state_widgets.dart';
import 'models/dashboard_model.dart';
import 'services/dashboard_service.dart';

class DashboardContent extends StatefulWidget {
  final DashboardService? service;
  final ValueChanged<int>? onNavigate;
  final ValueChanged<int>? onQuickCreate;

  const DashboardContent({
    super.key,
    this.service,
    this.onNavigate,
    this.onQuickCreate,
  });

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> {
  late final DashboardService _service;
  DashboardData? _data;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? DashboardService.instance;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.load();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.page,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(colors),
          const SizedBox(height: 26),
          if (_loading)
            const SizedBox(
              height: 220,
              child: AppLoadingState(message: 'Menyiapkan overview...'),
            )
          else if (_error != null)
            AppErrorState(
              message: 'Overview gagal dimuat',
              error: _error,
              onRetry: _load,
            )
          else
            _buildBentoGrid(_data!),
        ],
      ),
    );
  }

  Widget _buildHeader(AppColors colors) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning 👋',
                style: theme.textTheme.headlineLarge?.copyWith(
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Here is what is happening in your personal space.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.secondaryText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Muat ulang overview',
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border.all(color: colors.border),
              borderRadius: AppRadii.controlRadius,
            ),
            child: IconButton(
              onPressed: _load,
              icon: Icon(
                Icons.refresh_rounded,
                color: colors.secondaryText,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBentoGrid(DashboardData data) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < 680) {
          return Column(
            children: [
              _balanceCard(data),
              const SizedBox(height: 14),
              _journalCard(data),
              const SizedBox(height: 14),
              _goalCard(data),
              const SizedBox(height: 14),
              _projectCard(data),
              const SizedBox(height: 14),
              _memoriesCard(data),
              const SizedBox(height: 14),
              _quickActionsCard(),
              const SizedBox(height: 14),
              _activitiesCard(data),
            ],
          );
        }

        if (width < 1050) {
          final tile = (width - 14) / 2;
          return Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              SizedBox(width: tile, child: _balanceCard(data)),
              SizedBox(width: tile, child: _journalCard(data)),
              SizedBox(width: tile, child: _goalCard(data)),
              SizedBox(width: tile, child: _projectCard(data)),
              SizedBox(width: tile, child: _memoriesCard(data)),
              SizedBox(width: tile, child: _quickActionsCard()),
              SizedBox(width: width, child: _activitiesCard(data)),
            ],
          );
        }

        const gap = 14.0;
        final unit = (width - (gap * 5)) / 6;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(width: unit * 3 + gap * 2, child: _balanceCard(data)),
            SizedBox(width: unit * 3 + gap * 2, child: _journalCard(data)),
            SizedBox(width: unit * 2 + gap, child: _goalCard(data)),
            SizedBox(width: unit * 2 + gap, child: _projectCard(data)),
            SizedBox(width: unit * 2 + gap, child: _memoriesCard(data)),
            SizedBox(width: unit * 4 + gap * 3, child: _activitiesCard(data)),
            SizedBox(width: unit * 2 + gap, child: _quickActionsCard()),
          ],
        );
      },
    );
  }

  Widget _balanceCard(DashboardData data) {
    final colors = AppColors.of(context);
    final semantic = AppSemanticColors.of(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final background = isLight ? colors.primaryText : colors.primary;
    final foreground = colors.onPrimary;

    return SizedBox(
      height: 210,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadii.largeRadius,
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: foreground.withValues(alpha: 0.12),
                    borderRadius: AppRadii.controlRadius,
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    color: foreground,
                    size: 20,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: foreground.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    'THIS MONTH',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: foreground.withValues(alpha: 0.78),
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              'Total Balance',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: foreground.withValues(alpha: 0.68)),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                _rupiah(data.totalBalance),
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _darkStat(
                    context,
                    'Income',
                    _compactRupiah(data.monthlyIncome),
                    semantic.success,
                    foreground,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _darkStat(
                    context,
                    'Expense',
                    _compactRupiah(data.monthlyExpense),
                    semantic.danger,
                    foreground,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _darkStat(
    BuildContext context,
    String label,
    String value,
    Color semantic,
    Color foreground,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: semantic, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: foreground.withValues(alpha: 0.58)),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _journalCard(DashboardData data) {
    final colors = AppColors.of(context);
    final hasJournal = data.todayJournalTitle != null;

    return SizedBox(
      height: 210,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: _surfaceDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.1),
                    borderRadius: AppRadii.controlRadius,
                  ),
                  child: Icon(
                    Icons.auto_stories_rounded,
                    color: colors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'TODAY’S JOURNAL',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.secondaryText,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              hasJournal ? data.todayJournalTitle! : 'How is your day?',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            Text(
              hasJournal
                  ? 'Continue writing from where you left off.'
                  : 'Capture today’s thoughts and feelings.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.secondaryText),
            ),
            const Spacer(),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: widget.onNavigate == null
                    ? null
                    : () => widget.onNavigate!(2),
                child: Text(hasJournal ? 'Open journal' : 'Write now'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _goalCard(DashboardData data) {
    final colors = AppColors.of(context);
    final semantic = AppSemanticColors.of(context);
    final top = data.activeGoals.take(3).toList();
    final average = top.isEmpty
        ? 0
        : top.fold<int>(0, (sum, item) => sum + item.progress) / top.length;

    return SizedBox(
      height: 220,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: _surfaceDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle(
              context,
              icon: Icons.flag_rounded,
              title: 'Goals',
              subtitle: '${data.activeGoals.length} active',
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${average.round()}%',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.successContainer,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    'On track',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: semantic.success),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: LinearProgressIndicator(
                value: average / 100,
                minHeight: 8,
                backgroundColor: colors.surfaceSubtle,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 14),
            if (top.isEmpty)
              Text(
                'No active goals yet.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.secondaryText),
              )
            else
              ...top
                  .take(2)
                  .map(
                    (goal) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        goal.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _projectCard(DashboardData data) {
    final colors = AppColors.of(context);
    final top = data.activeProjects.take(3).toList();
    final average = top.isEmpty
        ? 0
        : top.fold<double>(0, (sum, item) => sum + item.progress) / top.length;

    return SizedBox(
      height: 220,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: _surfaceDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle(
              context,
              icon: Icons.folder_rounded,
              title: 'Projects',
              subtitle: '${data.activeProjects.length} active',
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${average.round()}%',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Icon(
                  Icons.trending_up_rounded,
                  color: colors.primary,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: LinearProgressIndicator(
                value: average / 100,
                minHeight: 8,
                backgroundColor: colors.surfaceSubtle,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 14),
            if (top.isEmpty)
              Text(
                'No active projects.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.secondaryText),
              )
            else
              ...top
                  .take(2)
                  .map(
                    (project) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        project.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _memoriesCard(DashboardData data) {
    final colors = AppColors.of(context);
    final semantic = AppSemanticColors.of(context);
    final memories = data.recentMemories.take(3).toList();

    return SizedBox(
      height: 220,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: _surfaceDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle(
              context,
              icon: Icons.photo_library_rounded,
              title: 'Memories',
              subtitle: '${data.recentMemories.length} recent',
            ),
            const SizedBox(height: 14),
            Expanded(
              child: memories.isEmpty
                  ? Center(
                      child: Text(
                        'No memories yet.',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.secondaryText),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final count = memories.length;
                        final tileWidth = count == 1
                            ? constraints.maxWidth
                            : (constraints.maxWidth - 8 * (count - 1)) / count;
                        return Row(
                          children: List.generate(count, (index) {
                            final memory = memories[index];
                            return Container(
                              width: tileWidth,
                              margin: EdgeInsets.only(
                                right: index == count - 1 ? 0 : 8,
                              ),
                              child: _MemoryThumbnail(
                                memory: memory,
                                index: index,
                                successContainer: semantic.successContainer,
                                warningContainer: semantic.warningContainer,
                              ),
                            );
                          }),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickActionsCard() {
    final colors = AppColors.of(context);
    final actions = [
      ('Tulis Jurnal', Icons.edit_note_rounded, 2),
      ('Tambah Memory', Icons.add_photo_alternate_outlined, 3),
      ('Tambah Goal', Icons.flag_outlined, 4),
      ('Tambah Project', Icons.add_task_rounded, 5),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final singleColumn = constraints.maxWidth < 200;
        final columns = singleColumn ? 1 : 2;
        final tileHeight = singleColumn ? 54.0 : 74.0;
        final cardHeight = singleColumn ? 388.0 : 258.0;
        final gridHeight = singleColumn ? 240.0 : 156.0;

        return SizedBox(
          height: cardHeight,
          child: Container(
            key: const Key('quick-actions-card'),
            padding: const EdgeInsets.all(18),
            decoration: _surfaceDecoration(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardTitle(
                  context,
                  icon: Icons.bolt_rounded,
                  title: 'Quick actions',
                  subtitle: 'Create in one tap',
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: gridHeight,
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      mainAxisExtent: tileHeight,
                      childAspectRatio: 1,
                    ),
                    itemCount: actions.length,
                    itemBuilder: (context, index) {
                      final action = actions[index];
                      return InkWell(
                        key: Key('quick-action-${action.$3}'),
                        borderRadius: AppRadii.controlRadius,
                        onTap: widget.onQuickCreate == null
                            ? null
                            : () => widget.onQuickCreate!(action.$3),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colors.surfaceSubtle,
                            borderRadius: AppRadii.controlRadius,
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              Icon(action.$2, color: colors.primary, size: 18),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  action.$1,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _activitiesCard(DashboardData data) {
    final colors = AppColors.of(context);
    final activities = data.recentActivities.take(5).toList();

    return SizedBox(
      height: 250,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: _surfaceDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle(
              context,
              icon: Icons.schedule_rounded,
              title: 'Recent activity',
              subtitle: '${activities.length} latest',
            ),
            const SizedBox(height: 8),
            Expanded(
              child: activities.isEmpty
                  ? Center(
                      child: Text(
                        'No recent activity.',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.secondaryText),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: activities.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: colors.divider),
                      itemBuilder: (context, index) {
                        final activity = activities[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: colors.primary.withValues(alpha: 0.09),
                                  borderRadius: AppRadii.controlRadius,
                                ),
                                child: Icon(
                                  _activityIcon(activity.module),
                                  color: colors.primary,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activity.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium,
                                    ),
                                    Text(
                                      '${activity.module} • ${_dateTime(activity.occurredAt)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: colors.secondaryText,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardTitle(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadii.controlRadius,
          ),
          child: Icon(icon, color: colors.primary, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: colors.secondaryText),
              ),
            ],
          ),
        ),
      ],
    );
  }

  BoxDecoration _surfaceDecoration(BuildContext context) {
    final colors = AppColors.of(context);
    return BoxDecoration(
      color: colors.surface,
      borderRadius: AppRadii.cardRadius,
      border: Border.all(color: colors.border),
      boxShadow: AppShadows.card,
    );
  }

  String _rupiah(int amount) {
    final raw = amount.toString();
    final buffer = StringBuffer();
    for (var index = 0; index < raw.length; index++) {
      if (index > 0 && (raw.length - index) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(raw[index]);
    }
    return 'Rp $buffer';
  }

  String _compactRupiah(int amount) {
    if (amount >= 1000000000) {
      return '${(amount / 1000000000).toStringAsFixed(1)} B';
    }
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)} jt';
    }
    if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)} rb';
    }
    return amount.toString();
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  String _dateTime(DateTime date) =>
      '${_date(date)} '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';

  IconData _activityIcon(String module) {
    return switch (module) {
      'Finance' => Icons.receipt_long_outlined,
      'Journal' => Icons.menu_book_outlined,
      'Memories' => Icons.photo_library_outlined,
      'Goals' => Icons.flag_outlined,
      'Projects' => Icons.work_outline,
      _ => Icons.history,
    };
  }
}

class _MemoryThumbnail extends StatelessWidget {
  final DashboardMemory memory;
  final int index;
  final Color successContainer;
  final Color warningContainer;

  const _MemoryThumbnail({
    required this.memory,
    required this.index,
    required this.successContainer,
    required this.warningContainer,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final palettes = [
      colors.primary.withValues(alpha: 0.14),
      successContainer,
      warningContainer,
    ];
    final icons = [
      Icons.photo_camera_rounded,
      Icons.favorite_rounded,
      Icons.wb_sunny_rounded,
    ];

    return ClipRRect(
      borderRadius: AppRadii.mediumRadius,
      child: Container(
        height: double.infinity,
        decoration: BoxDecoration(
          color: palettes[index % palettes.length],
          border: Border.all(color: colors.border),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Icon(
                icons[index % icons.length],
                color: colors.primary,
                size: 24,
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(8, 18, 8, 7),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      colors.primaryText.withValues(alpha: 0.72),
                    ],
                  ),
                ),
                child: Text(
                  memory.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
