import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_layout_tokens.dart';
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
          return _missing(context, width, height);
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            file,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _missing(context, width, height),
          ),
        );
      },
    );
  }
}

Widget _missing(BuildContext context, double? width, double? height) {
  final colors = AppColors.of(context);
  return Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: colors.surfaceSubtle,
      borderRadius: AppRadii.mediumRadius,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.broken_image_outlined, color: colors.secondaryText),
        SizedBox(height: 6),
        Text(
          'Foto tidak tersedia',
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.secondaryText, fontSize: 11),
        ),
      ],
    ),
  );
}
