import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/memory_model.dart';
import '../services/memory_service.dart';
import '../widgets/memory_photo.dart';

class MemoryEditorScreen extends StatefulWidget {
  final PersonalMemory? memory;
  final List<MemoryAlbum> albums;
  final MemoryService service;

  const MemoryEditorScreen({
    super.key,
    this.memory,
    required this.albums,
    required this.service,
  });

  @override
  State<MemoryEditorScreen> createState() => _MemoryEditorScreenState();
}

class _MemoryEditorScreenState extends State<MemoryEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _storyController;
  late final TextEditingController _locationController;
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  late String _category;
  int? _albumId;
  bool _favorite = false;
  bool _isSaving = false;
  final List<String> _newPhotos = [];
  final Set<int> _deletedPhotoIds = {};

  @override
  void initState() {
    super.initState();
    final memory = widget.memory;
    _titleController = TextEditingController(text: memory?.title ?? '');
    _storyController = TextEditingController(text: memory?.story ?? '');
    _locationController = TextEditingController(text: memory?.location ?? '');
    _date = memory?.memoryDate ?? DateTime.now();
    _category = memory?.category ?? MemoryCategory.personal;
    _albumId = memory?.albumId;
    _favorite = memory?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _storyController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      setState(() => _date = date);
    }
  }

  Future<void> _pickPhotos() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) {
      return;
    }
    final paths = files.map((file) => file.path).whereType<String>().toList();
    setState(() => _newPhotos.addAll(paths));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await widget.service.saveMemory(
        PersonalMemory(
          id: widget.memory?.id,
          albumId: _albumId,
          title: _titleController.text,
          story: _storyController.text,
          memoryDate: _date,
          location: _locationController.text,
          category: _category,
          isFavorite: _favorite,
        ),
        newPhotoPaths: _newPhotos,
        deletePhotoIds: _deletedPhotoIds.toList(),
      );
      if (!mounted) {
        return;
      }
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kenangan berhasil disimpan.')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan kenangan: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final existingPhotos = widget.memory?.photos
        .where((photo) => !_deletedPhotoIds.contains(photo.id))
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.memory == null ? 'Tambah Kenangan' : 'Edit Kenangan',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined, size: 18),
              label: const Text('Simpan'),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _titleController,
                    autofocus: widget.memory == null,
                    decoration: const InputDecoration(
                      labelText: 'Judul',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Judul tidak boleh kosong.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<int?>(
                          initialValue: _albumId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Album',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('Tanpa album'),
                            ),
                            ...widget.albums.map(
                              (album) => DropdownMenuItem<int?>(
                                value: album.id,
                                child: Text(album.name),
                              ),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => _albumId = value),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String>(
                          initialValue: _category,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Kategori',
                            border: OutlineInputBorder(),
                          ),
                          items: MemoryCategory.values
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(MemoryCategory.label(value)),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _category = value);
                            }
                          },
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(_formatDate(_date)),
                      ),
                      FilterChip(
                        selected: _favorite,
                        label: const Text('Favorit'),
                        avatar: const Icon(Icons.favorite_border, size: 17),
                        onSelected: (value) =>
                            setState(() => _favorite = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi',
                      hintText: 'Contoh: Jakarta, rumah, pantai',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _storyController,
                    minLines: 8,
                    maxLines: null,
                    decoration: const InputDecoration(
                      labelText: 'Cerita',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Cerita tidak boleh kosong.'
                        : null,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Foto',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isSaving ? null : _pickPhotos,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text('Pilih Foto'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if ((existingPhotos ?? const []).isEmpty &&
                      _newPhotos.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        border: Border.all(color: colors.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Belum ada foto. Foto akan disimpan di direktori aplikasi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.secondaryText),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        ...?existingPhotos?.map(
                          (photo) => _PhotoTile(
                            child: MemoryPhotoView(
                              photo: photo,
                              storage: widget.service.storage,
                              width: 150,
                              height: 120,
                            ),
                            onRemove: () =>
                                setState(() => _deletedPhotoIds.add(photo.id!)),
                          ),
                        ),
                        ..._newPhotos.asMap().entries.map(
                          (item) => _PhotoTile(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(item.value),
                                width: 150,
                                height: 120,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  width: 150,
                                  height: 120,
                                  color: colors.surfaceSubtle,
                                  child: const Icon(
                                    Icons.broken_image_outlined,
                                  ),
                                ),
                              ),
                            ),
                            onRemove: () =>
                                setState(() => _newPhotos.removeAt(item.key)),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final Widget child;
  final VoidCallback onRemove;

  const _PhotoTile({required this.child, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topRight,
      children: [
        child,
        IconButton(
          tooltip: 'Hapus foto',
          onPressed: onRemove,
          icon: CircleAvatar(
            radius: 13,
            backgroundColor: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.65),
            child: Icon(
              Icons.close,
              size: 16,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
