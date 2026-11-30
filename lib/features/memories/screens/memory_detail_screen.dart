import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../models/memory_model.dart';
import '../services/memory_service.dart';
import '../widgets/memory_photo.dart';
import 'memory_editor_screen.dart';

class MemoryDetailScreen extends StatefulWidget {
  final PersonalMemory memory;
  final List<MemoryAlbum> albums;
  final MemoryService service;

  const MemoryDetailScreen({
    super.key,
    required this.memory,
    required this.albums,
    required this.service,
  });

  @override
  State<MemoryDetailScreen> createState() => _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends State<MemoryDetailScreen> {
  late PersonalMemory _memory;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _memory = widget.memory;
  }

  Future<void> _edit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MemoryEditorScreen(
          memory: _memory,
          albums: widget.albums,
          service: widget.service,
        ),
      ),
    );
    if (changed == true && _memory.id != null && mounted) {
      final refreshed = await widget.service.getMemory(_memory.id!);
      if (refreshed != null && mounted) {
        setState(() => _memory = refreshed);
      }
    }
  }

  Future<void> _toggleFavorite() async {
    if (_memory.id == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.service.toggleFavorite(_memory.id!, !_memory.isFavorite);
      final refreshed = await widget.service.getMemory(_memory.id!);
      if (refreshed != null && mounted) {
        setState(() => _memory = refreshed);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah favorit: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDestructiveConfirmation(
      context: context,
      title: 'Hapus kenangan?',
      message:
          'Kenangan "${_memory.title}" dan semua fotonya akan dihapus permanen.',
    );
    if (!confirmed || _memory.id == null) {
      return;
    }
    try {
      setState(() => _busy = true);
      await widget.service.deleteMemory(_memory.id!);
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus kenangan: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final semantic = AppSemanticColors.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kenangan'),
        actions: [
          IconButton(
            onPressed: _busy ? null : _toggleFavorite,
            icon: Icon(
              _memory.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _memory.isFavorite ? semantic.danger : colors.secondaryText,
            ),
          ),
          IconButton(
            onPressed: _busy ? null : _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            onPressed: _busy ? null : _delete,
            icon: const Icon(
              Icons.delete_outline,
              color: Color(0xFFE78B8B),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _memory.title,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _chip(Icons.calendar_today_outlined, _formatDate(_memory.memoryDate)),
                _chip(
                  Icons.folder_outlined,
                  MemoryCategory.label(_memory.category),
                ),
                if (_memory.location != null)
                  _chip(Icons.location_on_outlined, _memory.location!),
              ],
            ),
            const SizedBox(height: 20),
            SelectableText(
              _memory.story,
              style: TextStyle(
                color: colors.primaryText,
                fontSize: 16,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 26),
            if (_memory.photos.isEmpty)
              const SizedBox()
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 750 ? 3 : 2;
                  final width =
                      (constraints.maxWidth - 12 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: _memory.photos
                        .map(
                          (photo) => MemoryPhotoView(
                            photo: photo,
                            storage: widget.service.storage,
                            width: width,
                            height: width * 0.72,
                          ),
                        )
                        .toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

Widget _chip(IconData icon, String text) {
  return Builder(builder: (context) {
    final colors = AppColors.of(context);
    return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: colors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: colors.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colors.secondaryText),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    ),
    );
  });
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
