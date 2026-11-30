import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_layout_tokens.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../data/backup/backup_service.dart';
import '../../../data/database/app_database.dart';
import '../../../shared/widgets/async_state_widgets.dart';

class SettingsScreen extends StatefulWidget {
  final BackupService? service;

  const SettingsScreen({super.key, this.service});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final BackupService _service;
  StorageInfo? _storageInfo;
  String _version = '-';
  bool _loading = true;
  bool _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? BackupService.instance;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final info = await PackageInfo.fromPlatform();
      final storage = await _service.storageInfo();
      if (!mounted) {
        return;
      }
      setState(() {
        _version = '${info.version}+${info.buildNumber}';
        _storageInfo = storage;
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

  Future<void> _backup() async {
    final directory = await FilePicker.pickDirectory(
      dialogTitle: 'Pilih lokasi penyimpanan backup',
    );
    if (directory == null) {
      return;
    }
    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');
    final path = p.join(
      directory.toFilePath(),
      'my-personal-space-$timestamp.zip',
    );
    setState(() => _busy = true);
    try {
      final result = await _service.createBackup(path);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Backup berhasil: ${result.path}\n'
            '${result.photoCount} foto • ${_size(result.byteSize)}',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Backup gagal: $error')));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _load();
      }
    }
  }

  Future<void> _restore() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Pilih backup My Personal Space',
      type: FileType.custom,
      allowedExtensions: const ['zip'],
    );
    final path = picked?.path;
    if (path == null) {
      return;
    }

    setState(() => _busy = true);
    try {
      final validation = await _service.validateBackup(path);
      if (!mounted) {
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Restore backup?'),
          content: Text(
            'Operasi ini mengganti database dan file aktif dari backup.\n\n'
            'Versi database: ${validation.databaseVersion}\n'
            'Foto dalam backup: ${validation.photoCount}\n\n'
            'Data aktif akan dipindahkan ke rollback directory terlebih dahulu. '
            'Pastikan aplikasi tidak sedang digunakan oleh proses lain.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppSemanticColors.of(dialogContext).danger,
                foregroundColor: AppSemanticColors.of(dialogContext).onDanger,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirmed != true) {
        return;
      }
      final result = await _service.restoreFromBackup(path);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Restore berhasil. Rollback data lama: '
            '${result.rollbackPath ?? 'tidak ada data lama'}',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Restore gagal: $error')));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _load();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Settings',
            style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Penyimpanan lokal, backup, dan informasi aplikasi.',
            style: TextStyle(color: colors.secondaryText),
          ),
          const SizedBox(height: 24),
          if (_loading)
            const SizedBox(
              height: 180,
              child: AppLoadingState(message: 'Memuat pengaturan...'),
            )
          else if (_error != null)
            AppErrorState(
              message: 'Informasi penyimpanan gagal dimuat',
              error: _error,
              onRetry: _load,
            )
          else ...[
            _section(
              title: 'Application',
              icon: Icons.info_outline,
              children: [
                _infoRow('Nama', 'My Personal Space'),
                _infoRow('Versi', _version),
                _infoRow('Database schema', 'v${AppDatabase.latestVersion}'),
              ],
            ),
            const SizedBox(height: 16),
            _section(
              title: 'Local Storage',
              icon: Icons.folder_outlined,
              children: [
                _pathRow('Database', _storageInfo?.databasePath ?? '-'),
                _pathRow('Files & photos', _storageInfo?.fileRootPath ?? '-'),
                _infoRow('Total size', _size(_storageInfo?.totalBytes ?? 0)),
              ],
            ),
            const SizedBox(height: 16),
            _section(
              title: 'Backup & Restore',
              icon: Icons.archive_outlined,
              children: [
                Text(
                  'Backup berisi snapshot SQLite dan seluruh foto Memories. '
                  'File ZIP dapat dipindahkan ke komputer lain.',
                  style: TextStyle(color: colors.secondaryText, height: 1.5),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : _backup,
                      icon: _busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.backup_outlined),
                      label: const Text('Backup Semua Data'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _restore,
                      icon: const Icon(Icons.restore_rounded),
                      label: const Text('Restore Backup'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Database lama tidak dihapus. Migrasi dan restore menyimpan '
                  'copy rollback serta memvalidasi integritas sebelum digunakan.',
                  style: TextStyle(
                    color: colors.secondaryText,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

Widget _section({
  required String title,
  required IconData icon,
  required List<Widget> children,
}) {
  return Builder(
    builder: (context) {
      final colors = AppColors.of(context);
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadii.cardRadius,
          border: Border.all(color: colors.border),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colors.primary),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      );
    },
  );
}

Widget _infoRow(String label, String value) {
  return Builder(
    builder: (context) {
      final colors = AppColors.of(context);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            SizedBox(
              width: 150,
              child: Text(label, style: TextStyle(color: colors.secondaryText)),
            ),
            Expanded(child: Text(value)),
          ],
        ),
      );
    },
  );
}

Widget _pathRow(String label, String value) {
  return Builder(
    builder: (context) {
      final colors = AppColors.of(context);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: Text(label, style: TextStyle(color: colors.secondaryText)),
            ),
            Expanded(child: SelectableText(value)),
          ],
        ),
      );
    },
  );
}

String _size(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
