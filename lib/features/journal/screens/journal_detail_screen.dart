import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_layout_tokens.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../models/journal_entry.dart';
import '../services/journal_service.dart';
import 'journal_editor_screen.dart';

class JournalDetailScreen extends StatefulWidget {
  final JournalEntry entry;
  final JournalService service;

  const JournalDetailScreen({
    super.key,
    required this.entry,
    required this.service,
  });

  @override
  State<JournalDetailScreen> createState() => _JournalDetailScreenState();
}

class _JournalDetailScreenState extends State<JournalDetailScreen> {
  late JournalEntry _entry;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _entry = widget.entry;
  }

  Future<void> _edit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => JournalEditorScreen(
          entry: _entry,
          service: widget.service,
        ),
      ),
    );
    if (changed != true || _entry.id == null) {
      return;
    }
    final refreshed = await widget.service.getEntry(_entry.id!);
    if (refreshed != null && mounted) {
      setState(() => _entry = refreshed);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDestructiveConfirmation(
      context: context,
      title: 'Hapus jurnal?',
      message:
          'Jurnal "${_entry.title}" dan relasi tags-nya akan dihapus permanen.',
    );
    if (!confirmed || _entry.id == null) {
      return;
    }

    setState(() => _isDeleting = true);
    try {
      await widget.service.deleteEntry(_entry.id!);
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Jurnal berhasil dihapus.')));
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menghapus jurnal: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Jurnal'),
        actions: [
          IconButton(
            tooltip: 'Edit jurnal',
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Hapus jurnal',
            onPressed: _isDeleting ? null : _delete,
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadii.largeRadius,
                border: Border.all(color: colors.border),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _entry.title,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _DetailChip(
                        icon: Icons.schedule_outlined,
                        label: _formatDateTime(_entry.entryAt),
                      ),
                      _DetailChip(
                        icon: Icons.emoji_emotions_outlined,
                        label: JournalMood.label(_entry.mood),
                      ),
                      _DetailChip(
                        icon: Icons.folder_outlined,
                        label: JournalCategory.label(_entry.category),
                      ),
                      ..._entry.tags.map(
                        (tag) => _DetailChip(
                          icon: Icons.tag_outlined,
                          label: tag,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 24),
                  SelectableText(
                    _entry.content,
                    style: const TextStyle(fontSize: 16, height: 1.7),
                  ),
                  const SizedBox(height: 28),
                  const Divider(),
                  const SizedBox(height: 14),
                  Text(
                    'Dibuat: ${_formatDateTime(_entry.createdAt ?? _entry.entryAt)}'
                    '\nDiperbarui: ${_formatDateTime(_entry.updatedAt ?? _entry.entryAt)}',
                    style: TextStyle(
                      color: colors.secondaryText,
                      fontSize: 12,
                      height: 1.5,
                    ),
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

class _DetailChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _DetailChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.secondaryText),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

String _formatDateTime(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year} '
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';
