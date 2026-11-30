import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/async_state_widgets.dart';
import '../models/project_model.dart';
import '../services/project_service.dart';
import '../widgets/project_card.dart';
import 'project_detail_screen.dart';

class ProjectsOverview extends StatefulWidget {
  final ProjectService? service;
  final bool startCreating;

  const ProjectsOverview({super.key, this.service, this.startCreating = false});

  @override
  State<ProjectsOverview> createState() => _ProjectsOverviewState();
}

class _ProjectsOverviewState extends State<ProjectsOverview> {
  late final ProjectService _service;
  final _searchController = TextEditingController();
  String? _category;
  bool _activeOnly = false;
  bool _loading = true;
  Object? _error;
  List<PersonalProject> _projects = const [];
  final Set<String> _categories = {};

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ProjectService.instance;
    _load().then((_) {
      if (mounted && widget.startCreating) {
        _showProjectDialog();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) {
      return;
    }
    final query = _searchController.text.trim();
    final category = _category;
    final activeOnly = _activeOnly;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final all = await _service.getProjects();
      if (!mounted) {
        return;
      }
      final displayed = category == null &&
              query.isEmpty &&
              !activeOnly
          ? all
          : await _service.getProjects(
              query: query,
              category: category,
              activeOnly: activeOnly,
            );
      if (!mounted) {
        return;
      }
      setState(() {
        _projects = displayed;
        _categories
          ..clear()
          ..addAll(all.map((project) => project.category));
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

  Future<void> _showProjectDialog([PersonalProject? project]) async {
    final nameController = TextEditingController(text: project?.name ?? '');
    final descriptionController = TextEditingController(
      text: project?.description ?? '',
    );
    final categoryController = TextEditingController(
      text: project?.category ?? 'Personal',
    );
    var startDate = project?.startDate ?? DateTime.now();
    DateTime? deadline = project?.deadline;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(project == null ? 'Tambah Project' : 'Edit Project'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Nama project',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: categoryController,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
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
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final value = await showDatePicker(
                            context: dialogContext,
                            initialDate: startDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (value != null) {
                            setDialogState(() => startDate = value);
                          }
                        },
                        icon: const Icon(Icons.start_outlined),
                        label: Text('Mulai ${_formatDate(startDate)}'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final value = await showDatePicker(
                            context: dialogContext,
                            initialDate: deadline ?? startDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (value != null) {
                            setDialogState(() => deadline = value);
                          }
                        },
                        icon: const Icon(Icons.flag_outlined),
                        label: Text(
                          deadline == null
                              ? 'Pilih deadline'
                              : 'Selesai ${_formatDate(deadline!)}',
                        ),
                      ),
                    ],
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
                  await _service.saveProject(
                    PersonalProject(
                      id: project?.id,
                      name: nameController.text,
                      description: descriptionController.text,
                      category: categoryController.text,
                      startDate: startDate,
                      deadline: deadline,
                    ),
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('Gagal menyimpan project: $error')),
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
    nameController.dispose();
    descriptionController.dispose();
    categoryController.dispose();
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
                onPressed: _showProjectDialog,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Project'),
              );
              final title = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Projects',
                    style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Atur project personal, task, dan subtask.',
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
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 320,
                child: TextField(
                  controller: _searchController,
                  onSubmitted: (_) => _load(),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Cari project...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String?>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Semua kategori'),
                    ),
                    ..._categories.map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => _category = value);
                    _load();
                  },
                ),
              ),
              FilterChip(
                selected: _activeOnly,
                label: const Text('Aktif'),
                onSelected: (value) {
                  setState(() => _activeOnly = value);
                  _load();
                },
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_loading)
            const SizedBox(
              height: 180,
              child: AppLoadingState(message: 'Memuat project...'),
            )
          else if (_error != null)
            AppErrorState(
              message: 'Project gagal dimuat',
              error: _error,
              onRetry: _load,
            )
          else if (_projects.isEmpty)
            const AppEmptyState(
              icon: Icons.work_outline_rounded,
              title: 'Belum ada project',
              description: 'Buat project dan susun pekerjaan dalam Kanban board.',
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
                  children: _projects
                      .map(
                        (project) => SizedBox(
                          width: width,
                          child: ProjectCard(
                            project: project,
                            onTap: () async {
                              await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProjectDetailScreen(
                                    project: project,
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
      ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
