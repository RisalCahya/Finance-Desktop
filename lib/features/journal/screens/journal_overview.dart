import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/async_state_widgets.dart';
import '../models/journal_entry.dart';
import '../services/journal_service.dart';
import '../widgets/journal_calendar.dart';
import '../widgets/journal_card.dart';
import 'journal_detail_screen.dart';
import 'journal_editor_screen.dart';

enum _JournalView { list, calendar }

class JournalOverview extends StatefulWidget {
  final JournalService? service;
  final bool startCreating;

  const JournalOverview({super.key, this.service, this.startCreating = false});

  @override
  State<JournalOverview> createState() => _JournalOverviewState();
}

class _JournalOverviewState extends State<JournalOverview> {
  late final JournalService _service;
  final _searchController = TextEditingController();

  List<JournalEntry> _entries = const [];
  List<String> _availableTags = const [];
  Map<DateTime, int> _calendarCounts = const {};
  _JournalView _view = _JournalView.list;
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDate;
  String? _selectedMood;
  String? _selectedCategory;
  String? _selectedTag;
  bool _isLoading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? JournalService.instance;
    _load().then((_) {
      if (mounted && widget.startCreating) {
        _openEditor();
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
      _isLoading = true;
      _error = null;
    });
    try {
      final entriesFuture = _service.getEntries(
        filter: JournalFilter(
          query: _searchController.text,
          date: _selectedDate,
          mood: _selectedMood,
          category: _selectedCategory,
          tag: _selectedTag,
        ),
      );
      final tagsFuture = _service.getTags();
      final calendarFuture = _service.getCalendarCounts(
        year: _calendarMonth.year,
        month: _calendarMonth.month,
      );
      final results = await Future.wait<Object>([
        entriesFuture,
        tagsFuture,
        calendarFuture,
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _entries = results[0] as List<JournalEntry>;
        _availableTags = results[1] as List<String>;
        _calendarCounts = results[2] as Map<DateTime, int>;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _openEditor([JournalEntry? entry]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => JournalEditorScreen(entry: entry, service: _service),
      ),
    );
    if (changed == true) {
      await _load();
    }
  }

  Future<void> _openDetail(JournalEntry entry) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => JournalDetailScreen(entry: entry, service: _service),
      ),
    );
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      setState(() => _selectedDate = date);
      await _load();
    }
  }

  void _changeMonth(int offset) {
    setState(() {
      _calendarMonth = DateTime(
        _calendarMonth.year,
        _calendarMonth.month + offset,
      );
      _selectedDate = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 22),
          _buildToolbar(),
          const SizedBox(height: 18),
          if (_isLoading)
            const SizedBox(
              height: 180,
              child: AppLoadingState(message: 'Memuat jurnal...'),
            )
          else if (_error != null)
            AppErrorState(
              message: 'Jurnal gagal dimuat',
              error: _error,
              onRetry: _load,
            )
          else if (_view == _JournalView.calendar)
            _buildCalendarView()
          else
            _buildListView(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colors = AppColors.of(context);
        final button = FilledButton.icon(
          onPressed: () => _openEditor(),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Tulis Jurnal'),
        );
        final heading =         Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Journal',
              style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Catat hari, perasaan, dan pengalaman yang berarti.',
              style: TextStyle(color: colors.secondaryText),
            ),
          ],
        );
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, const SizedBox(height: 16), button],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            button,
          ],
        );
      },
    );
  }

  Widget _buildToolbar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final search = TextField(
              controller: _searchController,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _searchController.clear();
                          _load();
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                hintText: 'Cari judul atau isi jurnal...',
                border: const OutlineInputBorder(),
              ),
            );
            final viewToggle = SegmentedButton<_JournalView>(
              segments: const [
                ButtonSegment(
                  value: _JournalView.list,
                  icon: Icon(Icons.view_list_rounded),
                  label: Text('Daftar'),
                ),
                ButtonSegment(
                  value: _JournalView.calendar,
                  icon: Icon(Icons.calendar_month_rounded),
                  label: Text('Kalender'),
                ),
              ],
              selected: {_view},
              onSelectionChanged: (selected) =>
                  setState(() => _view = selected.first),
            );
            if (constraints.maxWidth < 700) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [search, const SizedBox(height: 12), viewToggle],
              );
            }
            return Row(
              children: [
                Expanded(child: search),
                const SizedBox(width: 14),
                viewToggle,
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _buildFilterDropdown<String>(
              label: 'Mood',
              value: _selectedMood,
              width: 165,
              items: [
                const DropdownMenuItem(value: null, child: Text('Semua mood')),
                ...JournalMood.values.map(
                  (mood) => DropdownMenuItem(
                    value: mood,
                    child: Text(JournalMood.label(mood)),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _selectedMood = value);
                _load();
              },
            ),
            _buildFilterDropdown<String>(
              label: 'Kategori',
              value: _selectedCategory,
              width: 190,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Semua kategori'),
                ),
                ...JournalCategory.values.map(
                  (category) => DropdownMenuItem(
                    value: category,
                    child: Text(JournalCategory.label(category)),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _selectedCategory = value);
                _load();
              },
            ),
            _buildFilterDropdown<String>(
              label: 'Tag',
              value: _selectedTag,
              width: 180,
              items: [
                const DropdownMenuItem(value: null, child: Text('Semua tag')),
                ..._availableTags.map(
                  (tag) => DropdownMenuItem(value: tag, child: Text(tag)),
                ),
              ],
              onChanged: (value) {
                setState(() => _selectedTag = value);
                _load();
              },
            ),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 17),
              label: Text(
                _selectedDate == null
                    ? 'Semua tanggal'
                    : _formatDate(_selectedDate!),
              ),
            ),
            if (_hasFilter)
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _selectedDate = null;
                    _selectedMood = null;
                    _selectedCategory = null;
                    _selectedTag = null;
                  });
                  _load();
                },
                icon: const Icon(Icons.filter_alt_off_outlined, size: 17),
                label: const Text('Reset'),
              ),
          ],
        ),
      ],
    );
  }

  bool get _hasFilter =>
      _searchController.text.trim().isNotEmpty ||
      _selectedDate != null ||
      _selectedMood != null ||
      _selectedCategory != null ||
      _selectedTag != null;

  Widget _buildFilterDropdown<T>({
    required String label,
    required T? value,
    required double width,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildListView() {
    if (_entries.isEmpty) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: _hasFilter ? 'Tidak ada jurnal yang cocok' : 'Belum ada jurnal',
        description: _hasFilter
            ? 'Coba ubah kata kunci atau filter pencarian.'
            : 'Mulai tulis pengalaman, pikiran, atau perasaanmu hari ini.',
        action: _hasFilter
            ? null
            : FilledButton.icon(
                onPressed: () => _openEditor(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tulis Jurnal Pertama'),
              ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final entry = _entries[index];
        return JournalCard(entry: entry, onTap: () => _openDetail(entry));
      },
    );
  }

  Widget _buildCalendarView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final calendar = JournalCalendar(
          month: _calendarMonth,
          selectedDate: _selectedDate,
          counts: _calendarCounts,
          onMonthChanged: _changeMonth,
          onDateSelected: (date) {
            setState(() => _selectedDate = date);
            _load();
          },
        );
        final entries = _entriesForSelectedDate();
        final detail = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedDate == null
                  ? 'Pilih tanggal'
                  : 'Jurnal ${_formatDate(_selectedDate!)}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (_selectedDate == null)
              Text(
                'Pilih tanggal di kalender untuk melihat jurnal.',
                style: TextStyle(color: AppColors.of(context).secondaryText),
              )
            else if (entries.isEmpty)
              const AppEmptyState(
                icon: Icons.menu_book_outlined,
                title: 'Belum ada jurnal',
                description: 'Tidak ada jurnal pada tanggal yang dipilih.',
              )
            else
              ...entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: JournalCard(
                    entry: entry,
                    onTap: () => _openDetail(entry),
                  ),
                ),
              ),
          ],
        );
        if (constraints.maxWidth < 850) {
          return Column(
            children: [
              calendar,
              const SizedBox(height: 20),
              SizedBox(width: double.infinity, child: detail),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: constraints.maxWidth * 0.57, child: calendar),
            const SizedBox(width: 20),
            Expanded(child: detail),
          ],
        );
      },
    );
  }

  List<JournalEntry> _entriesForSelectedDate() {
    if (_selectedDate == null) {
      return const [];
    }
    final key =
        '${_selectedDate!.year.toString().padLeft(4, '0')}-'
        '${_selectedDate!.month.toString().padLeft(2, '0')}-'
        '${_selectedDate!.day.toString().padLeft(2, '0')}';
    return _entries.where((entry) => entry.entryDateKey == key).toList();
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
