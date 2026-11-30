import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_layout_tokens.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../shared/widgets/async_state_widgets.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../models/memory_model.dart';
import '../services/memory_service.dart';
import '../widgets/memory_photo.dart';
import 'memory_detail_screen.dart';
import 'memory_editor_screen.dart';

enum _MemoryView { gallery, timeline }

class MemoriesOverview extends StatefulWidget {
  final MemoryService? service;
  final bool startCreating;

  const MemoriesOverview({super.key, this.service, this.startCreating = false});

  @override
  State<MemoriesOverview> createState() => _MemoriesOverviewState();
}

class _MemoriesOverviewState extends State<MemoriesOverview> {
  late final MemoryService _service;
  final _searchController = TextEditingController();
  List<PersonalMemory> _memories = const [];
  List<MemoryAlbum> _albums = const [];
  _MemoryView _view = _MemoryView.gallery;
  String? _category;
  int? _albumId;
  bool _favoritesOnly = false;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? MemoryService.instance;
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
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        _service.getMemories(
          filter: MemoryFilter(
            query: _searchController.text,
            category: _category,
            albumId: _albumId,
            favoritesOnly: _favoritesOnly,
          ),
        ),
        _service.getAlbums(),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _memories = results[0] as List<PersonalMemory>;
        _albums = results[1] as List<MemoryAlbum>;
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

  Future<void> _openEditor([PersonalMemory? memory]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MemoryEditorScreen(
          memory: memory,
          albums: _albums,
          service: _service,
        ),
      ),
    );
    if (changed == true && mounted) {
      await _load();
    }
  }

  Future<void> _openDetail(PersonalMemory memory) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MemoryDetailScreen(
          memory: memory,
          albums: _albums,
          service: _service,
        ),
      ),
    );
    if (mounted) {
      await _load();
    }
  }

  Future<void> _showAlbumDialog([MemoryAlbum? album]) async {
    final nameController = TextEditingController(text: album?.name ?? '');
    final descriptionController = TextEditingController(
      text: album?.description ?? '',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(album == null ? 'Tambah Album' : 'Edit Album'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama album',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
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
            onPressed: () async {
              try {
                await _service.saveAlbum(
                  MemoryAlbum(
                    id: album?.id,
                    name: nameController.text,
                    description: descriptionController.text,
                  ),
                );
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
              } catch (error) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text('Gagal menyimpan album: $error')),
                  );
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameController.dispose();
    descriptionController.dispose();
    if (saved == true) {
      await _load();
    }
  }

  Future<void> _manageAlbums() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Album'),
        content: SizedBox(
          width: 440,
          child: _albums.isEmpty
              ? const Text('Belum ada album.')
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: _albums.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (_, index) {
                    final album = _albums[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(album.name),
                      subtitle: album.description == null
                          ? null
                          : Text(album.description!),
                      trailing: Wrap(
                        children: [
                          IconButton(
                            tooltip: 'Edit album',
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              _showAlbumDialog(album);
                            },
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Hapus album',
                            onPressed: () async {
                              final confirmed =
                                  await showDestructiveConfirmation(
                                    context: dialogContext,
                                    title: 'Hapus album?',
                                    message:
                                        'Kenangan tetap disimpan dan tidak dihapus.',
                                  );
                              if (confirmed) {
                                await _service.deleteAlbum(album.id!);
                                if (dialogContext.mounted) {
                                  Navigator.pop(dialogContext);
                                }
                                await _load();
                              }
                            },
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Color(0xFFE78B8B),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _showAlbumDialog();
            },
            icon: const Icon(Icons.add),
            label: const Text('Tambah Album'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(),
          const SizedBox(height: 22),
          _filters(),
          const SizedBox(height: 18),
          if (_loading)
            const SizedBox(
              height: 180,
              child: AppLoadingState(message: 'Memuat kenangan...'),
            )
          else if (_error != null)
            AppErrorState(
              message: 'Kenangan gagal dimuat',
              error: _error,
              onRetry: _load,
            )
          else if (_memories.isEmpty)
            AppEmptyState(
              icon: Icons.photo_library_outlined,
              title: 'Belum ada kenangan',
              description:
                  'Simpan foto dan cerita penting di perangkatmu sendiri.',
              action: FilledButton.icon(
                onPressed: _openEditor,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Tambah Kenangan'),
              ),
            )
          else if (_view == _MemoryView.timeline)
            _timeline()
          else
            _gallery(),
        ],
      ),
    );
  }

  Widget _header() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colors = AppColors.of(context);
        final actions = Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _manageAlbums,
              icon: const Icon(Icons.photo_album_outlined),
              label: const Text('Album'),
            ),
            FilledButton.icon(
              onPressed: _openEditor,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Tambah Kenangan'),
            ),
          ],
        );
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Memories',
              style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Koleksi foto dan cerita yang ingin selalu kamu simpan.',
              style: TextStyle(color: colors.secondaryText),
            ),
          ],
        );
        if (constraints.maxWidth < 650) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, const SizedBox(height: 16), actions],
          );
        }
        return Row(children: [Expanded(child: title), actions]);
      },
    );
  }

  Widget _filters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final search = TextField(
              controller: _searchController,
              onSubmitted: (_) => _load(),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari judul, cerita, atau lokasi...',
                border: OutlineInputBorder(),
              ),
            );
            final toggle = SegmentedButton<_MemoryView>(
              segments: const [
                ButtonSegment(
                  value: _MemoryView.gallery,
                  icon: Icon(Icons.grid_view_rounded),
                  label: Text('Galeri'),
                ),
                ButtonSegment(
                  value: _MemoryView.timeline,
                  icon: Icon(Icons.timeline_rounded),
                  label: Text('Timeline'),
                ),
              ],
              selected: {_view},
              onSelectionChanged: (value) =>
                  setState(() => _view = value.first),
            );
            if (constraints.maxWidth < 650) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [search, const SizedBox(height: 12), toggle],
              );
            }
            return Row(
              children: [
                Expanded(child: search),
                const SizedBox(width: 14),
                toggle,
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String?>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Semua kategori'),
                  ),
                  ...MemoryCategory.values.map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(MemoryCategory.label(category)),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _category = value);
                  _load();
                },
              ),
            ),
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<int?>(
                initialValue: _albumId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Album',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Semua album'),
                  ),
                  ..._albums.map(
                    (album) => DropdownMenuItem(
                      value: album.id,
                      child: Text(album.name),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _albumId = value);
                  _load();
                },
              ),
            ),
            FilterChip(
              selected: _favoritesOnly,
              avatar: const Icon(Icons.favorite_border, size: 17),
              label: const Text('Favorit'),
              onSelected: (value) {
                setState(() => _favoritesOnly = value);
                _load();
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _gallery() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 3
            : constraints.maxWidth >= 620
            ? 2
            : 1;
        final width = (constraints.maxWidth - 16 * (columns - 1)) / columns;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: _memories
              .map(
                (memory) => SizedBox(
                  width: width,
                  child: _MemoryCard(
                    memory: memory,
                    service: _service,
                    onTap: () => _openDetail(memory),
                    onFavorite: () async {
                      await _service.toggleFavorite(
                        memory.id!,
                        !memory.isFavorite,
                      );
                      await _load();
                    },
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _timeline() {
    final colors = AppColors.of(context);
    return Column(
      children: [
        for (var index = 0; index < _memories.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 74,
                  child: Text(
                    _formatDate(_memories[index].memoryDate),
                    style: TextStyle(
                      color: colors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  child: _MemoryCard(
                    memory: _memories[index],
                    service: _service,
                    onTap: () => _openDetail(_memories[index]),
                    onFavorite: () async {
                      await _service.toggleFavorite(
                        _memories[index].id!,
                        !_memories[index].isFavorite,
                      );
                      await _load();
                    },
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MemoryCard extends StatelessWidget {
  final PersonalMemory memory;
  final MemoryService service;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  const _MemoryCard({
    required this.memory,
    required this.service,
    required this.onTap,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final semantic = AppSemanticColors.of(context);
    final photo = memory.photos.firstOrNull;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadii.cardRadius,
          border: Border.all(color: colors.border),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 180,
                  child: photo == null
                      ? Container(
                          decoration: BoxDecoration(
                            color: colors.surfaceSubtle,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(14),
                            ),
                          ),
                          child: Icon(
                            Icons.photo_outlined,
                            color: colors.secondaryText,
                            size: 42,
                          ),
                        )
                      : MemoryPhotoView(
                          photo: photo,
                          storage: service.storage,
                          width: double.infinity,
                          height: 180,
                        ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.scrim.withValues(alpha: 0.65),
                    ),
                    onPressed: onFavorite,
                    icon: Icon(
                      memory.isFavorite
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: memory.isFavorite
                          ? semantic.danger
                          : colors.onPrimary,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    memory.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    memory.story,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.secondaryText,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${_formatDate(memory.memoryDate)} • '
                    '${MemoryCategory.label(memory.category)}'
                    '${memory.location == null ? '' : ' • ${memory.location}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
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
