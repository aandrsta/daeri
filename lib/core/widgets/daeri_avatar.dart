import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Shared circular user avatar (photo file with pastel gradient initial fallback).
class DaeriAvatar extends StatelessWidget {
  const DaeriAvatar({
    super.key,
    required this.displayName,
    this.avatarImagePath = '',
    this.size = 40,
    this.showBorder = false,
  });

  final String displayName;
  final String avatarImagePath;
  final double size;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final hasFile =
        avatarImagePath.isNotEmpty && File(avatarImagePath).existsSync();
    final initial =
        (displayName.isEmpty ? 'D' : displayName[0]).toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.dustyRose, AppColors.lavender],
        ),
        border: showBorder
            ? Border.all(color: AppColors.dustyRose, width: 1.5)
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: hasFile
          ? Image.file(File(avatarImagePath), fit: BoxFit.cover)
          : Center(
              child: Text(
                initial,
                style: (size >= 44
                        ? AppTextStyles.titleMedium
                        : AppTextStyles.labelLarge)
                    .copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
    );
  }
}
