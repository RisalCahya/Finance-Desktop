import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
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
      if (!mounted) {
        return;
      }
      setState(() {
        _data = data;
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Good morning 👋',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Your personal life, in one calm overview.',
                      style: TextStyle(color: AppTheme.mutedColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              IconButton(
                onPressed: _load,
                tooltip: 'Muat ulang overview',
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 28),
          if (_loading)
            const SizedBox(
              height: 180,
              child: AppLoadingState(message: 'Menyiapkan overview...'),
            )
          else if (_error != null)
            AppErrorState(
              message: 'Overview gagal dimuat',
              error: _error,
              onRetry: _load,
            )
          else ...[
            _summaryCards(_data!),
            const SizedBox(height: 24),
            _quickActions(),
            const SizedBox(height: 30),
            _sectionTitle('TODAY'),
            const SizedBox(height: 12),
            _todayCard(_data!),
            const SizedBox(height: 26),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 820;
                final goals = _progressPanel(
                  title: 'Goals progress',
                  empty: 'Belum ada goal aktif.',
                  items: _data!.activeGoals
                      .map(
                        (goal) => (goal.title, goal.progress.toDouble()),
                      )
                      .toList(),
                );
                final projects = _progressPanel(
                  title: 'Active projects',
                  empty: 'Belum ada project aktif.',
                  items: _data!.activeProjects
                      .map((project) => (project.name, project.progress))
                      .toList(),
                );
                if (!wide) {
                  return Column(
                    children: [goals, const SizedBox(height: 14), projects],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: goals),
                    const SizedBox(width: 14),
                    Expanded(child: projects),
                  ],
                );
              },
            ),
            const SizedBox(height: 26),
            _sectionTitle('RECENT MEMORIES'),
            const SizedBox(height: 12),
            _recentMemories(_data!),
            const SizedBox(height: 26),
            _sectionTitle('RECENT ACTIVITIES'),
            const SizedBox(height: 12),
            _activities(_data!),
          ],
        ],
      ),
    );
  }

  Widget _summaryCards(DashboardData data) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        final width = (constraints.maxWidth - 16 * (columns - 1)) / columns;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SummaryCard(
              width: width,
              title: 'Total Balance',
              value: _rupiah(data.totalBalance),
              subtitle: 'Seluruh rekening Finance',
              icon: Icons.account_balance_wallet_rounded,
              color: AppTheme.accentColor,
            ),
            SummaryCard(
              width: width,
              title: 'Income This Month',
              value: _rupiah(data.monthlyIncome),
              subtitle: 'Pemasukan bulan ini',
              icon: Icons.south_west_rounded,
              color: const Color(0xFF58C9A5),
            ),
            SummaryCard(
              width: width,
              title: 'Expense This Month',
              value: _rupiah(data.monthlyExpense),
              subtitle: 'Pengeluaran bulan ini',
              icon: Icons.north_east_rounded,
              color: const Color(0xFFE78B8B),
            ),
          ],
        );
      },
    );
  }

  Widget _quickActions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _action('Tulis Jurnal', Icons.edit_note_rounded, 2),
          _action('Tambah Memory', Icons.add_photo_alternate_outlined, 3),
          _action('Tambah Goal', Icons.flag_outlined, 4),
          _action('Tambah Project', Icons.add_task_rounded, 5),
        ],
      ),
    );
  }

  Widget _action(String label, IconData icon, int index) {
    return FilledButton.tonalIcon(
      onPressed: widget.onQuickCreate == null
          ? null
          : () => widget.onQuickCreate!(index),
      icon: Icon(icon),
      label: Text(label),
    );
  }

  Widget _todayCard(DashboardData data) {
    final hasJournal = data.todayJournalTitle != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF293A60), Color(0xFF202B43)],
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.menu_book_rounded,
            color: Color(0xFFB8C9FF),
            size: 34,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasJournal ? 'Today’s journal' : 'How is your day?',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  hasJournal
                      ? data.todayJournalTitle!
                      : 'Kamu belum menulis jurnal hari ini.',
                  style: const TextStyle(color: Color(0xFFBBC6DE)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: widget.onNavigate == null
                ? null
                : () => widget.onNavigate!(2),
            child: Text(hasJournal ? 'Buka Journal' : 'Tulis'),
          ),
        ],
      ),
    );
  }

  Widget _progressPanel({
    required String title,
    required String empty,
    required List<(String, double)> items,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Text(empty, style: const TextStyle(color: AppTheme.mutedColor))
          else
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${item.$2.round()}%',
                          style: const TextStyle(
                            color: AppTheme.mutedColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: item.$2 / 100,
                        minHeight: 7,
                        backgroundColor: const Color(0xFF30394B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _recentMemories(DashboardData data) {
    if (data.recentMemories.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: _panelDecoration(),
        child: const Text(
          'Belum ada memories.',
          style: TextStyle(color: AppTheme.mutedColor),
        ),
      );
    }
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: data.recentMemories
          .map(
            (memory) => Container(
              width: 220,
              padding: const EdgeInsets.all(16),
              decoration: _panelDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    color: Color(0xFFC08BEE),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    memory.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${_date(memory.memoryDate)}'
                    '${memory.location == null ? '' : ' • ${memory.location}'}',
                    style: const TextStyle(
                      color: AppTheme.mutedColor,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _activities(DashboardData data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: _panelDecoration(),
      child: data.recentActivities.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Belum ada aktivitas terbaru.',
                style: TextStyle(color: AppTheme.mutedColor),
              ),
            )
          : Column(
              children: data.recentActivities
                  .map(
                    (activity) => ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF293143),
                        child: Icon(
                          _activityIcon(activity.module),
                          color: AppTheme.accentColor,
                          size: 18,
                        ),
                      ),
                      title: Text(activity.title),
                      subtitle: Text(
                        '${activity.module} • ${_dateTime(activity.occurredAt)}',
                      ),
                    ),
                  )
                  .toList(),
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
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(color: AppTheme.mutedColor, fontSize: 12),
          ),
          const SizedBox(height: 7),
          FittedBox(
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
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

BoxDecoration _panelDecoration() {
  return BoxDecoration(
    color: AppTheme.cardColor,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: const Color(0xFF293143)),
  );
}

Widget _sectionTitle(String title) {
  return Text(
    title,
    style: const TextStyle(
      color: AppTheme.mutedColor,
      fontSize: 11,
      letterSpacing: 1.5,
      fontWeight: FontWeight.bold,
    ),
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
