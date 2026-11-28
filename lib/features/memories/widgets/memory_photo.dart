import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/storage/local_file_storage.dart';
import '../models/memory_model.dart';

class MemoryPhotoView extends StatelessWidget {
  final MemoryPhoto photo;
  final LocalFileStorage storage;
  final double? width;
  final double? height;

  const MemoryPhotoView({
    super.key,
    required this.photo,
    required this.storage,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final file = File(storage.resolve(photo.relativePath));
    return FutureBuilder<bool>(
      future: file.exists(),
      builder: (context, snapshot) {
        if (snapshot.data != true) {
          return _missing(width, height);
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            file,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _missing(width, height),
          ),
        );
      },
    );
  }
}

Widget _missing(double? width, double? height) {
  return Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFF252D3F),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.broken_image_outlined, color: AppTheme.mutedColor),
        SizedBox(height: 6),
        Text(
          'Foto tidak tersedia',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.mutedColor, fontSize: 11),
        ),
      ],
    ),
  );
}
