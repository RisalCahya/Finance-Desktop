import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../models/journal_entry.dart';
import '../services/journal_service.dart';

class JournalEditorScreen extends StatefulWidget {
  final JournalEntry? entry;
  final JournalService service;

  const JournalEditorScreen({super.key, this.entry, required this.service});

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  final _tagController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late DateTime _entryAt;
  late String _mood;
  late String _category;
  late List<String> _tags;
  List<String> _availableTags = const [];
  bool _isSaving = false;
  String? _tagError;
  String? _tagLoadError;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _titleController = TextEditingController(text: entry?.title ?? '');
    _contentController = TextEditingController(text: entry?.content ?? '');
    _entryAt = entry?.entryAt ?? DateTime.now();
    _mood = entry?.mood ?? JournalMood.neutral;
    _category = entry?.category ?? JournalCategory.personal;
    _tags = [...?entry?.tags];
    _loadTags();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _loadTags() async {
    try {
      final tags = await widget.service.getTags();
      if (mounted) {
        setState(() {
          _availableTags = tags;
          _tagLoadError = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _tagLoadError = error.toString());
      }
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _entryAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) {
      setState(() {
        _entryAt = DateTime(
          date.year,
          date.month,
          date.day,
          _entryAt.hour,
          _entryAt.minute,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_entryAt),
    );
    if (time != null && mounted) {
      setState(() {
        _entryAt = DateTime(
          _entryAt.year,
          _entryAt.month,
          _entryAt.day,
          time.hour,
          time.minute,
        );
      });
    }
  }

  void _addTag(String rawTag) {
    final tag = rawTag.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (tag.isEmpty) {
      setState(() => _tagError = 'Tag tidak boleh kosong.');
      return;
    }
    if (_tags.any((value) => value.toLowerCase() == tag.toLowerCase())) {
      setState(() => _tagError = 'Tag sudah ditambahkan.');
      return;
    }
    setState(() {
      _tags.add(tag);
      _tagError = null;
      _tagController.clear();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await widget.service.saveEntry(
        JournalEntry(
          id: widget.entry?.id,
          title: _titleController.text,
          content: _contentController.text,
          entryAt: _entryAt,
          mood: _mood,
          category: _category,
          tags: _tags,
        ),
      );
      if (!mounted) {
        return;
      }
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.entry == null
                ? 'Jurnal berhasil dibuat.'
                : 'Jurnal berhasil diperbarui.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan jurnal: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final semantic = AppSemanticColors.of(context);
    final suggestions = _availableTags
        .where(
          (tag) =>
              !_tags.any(
                (selected) => selected.toLowerCase() == tag.toLowerCase(),
              ),
        )
        .take(8)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry == null ? 'Tulis Jurnal' : 'Edit Jurnal'),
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
            constraints: const BoxConstraints(maxWidth: 880),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _titleController,
                    autofocus: widget.entry == null,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Judul',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Judul tidak boleh kosong.'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: 210,
                        child: DropdownButtonFormField<String>(
                          initialValue: _mood,
                          decoration: const InputDecoration(
                            labelText: 'Mood',
                            border: OutlineInputBorder(),
                          ),
                          items: JournalMood.values
                              .map(
                                (mood) => DropdownMenuItem(
                                  value: mood,
                                  child: Text(JournalMood.label(mood)),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _mood = value);
                            }
                          },
                        ),
                      ),
                      SizedBox(
                        width: 210,
                        child: DropdownButtonFormField<String>(
                          initialValue: _category,
                          decoration: const InputDecoration(
                            labelText: 'Kategori',
                            border: OutlineInputBorder(),
                          ),
                          items: JournalCategory.values
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category,
                                  child: Text(JournalCategory.label(category)),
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
                        label: Text(_formatDate(_entryAt)),
                      ),
                      OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.schedule_outlined),
                        label: Text(_formatTime(_entryAt)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tagController,
                          onSubmitted: _addTag,
                          decoration: InputDecoration(
                            labelText: 'Tags',
                            hintText: 'Tambah tag dan tekan Enter',
                            errorText: _tagError,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: () => _addTag(_tagController.text),
                        child: const Text('Tambah'),
                      ),
                    ],
                  ),
                  if (_tags.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _tags
                          .map(
                            (tag) => InputChip(
                              label: Text('#$tag'),
                              onDeleted: () =>
                                  setState(() => _tags.remove(tag)),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  if (suggestions.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Gunakan kembali',
                      style: TextStyle(
                        color: colors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 8,
                      children: suggestions
                          .map(
                            (tag) => ActionChip(
                              label: Text('#$tag'),
                              onPressed: () => _addTag(tag),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  if (_tagLoadError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Saran tag tidak dapat dimuat: $_tagLoadError',
                      style: TextStyle(
                          color: semantic.danger,
                          fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _contentController,
                    minLines: 14,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    decoration: const InputDecoration(
                      labelText: 'Isi jurnal',
                      hintText: 'Tuliskan apa yang sedang kamu rasakan...',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Isi jurnal tidak boleh kosong.'
                        : null,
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

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

String _formatTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';
