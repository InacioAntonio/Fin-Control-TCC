import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/typography.dart';

class ProfileAvatar extends StatelessWidget {
  final String initials;
  final File? selectedImage;
  final String? currentAvatarUrl;
  final VoidCallback onPickImage;

  const ProfileAvatar({
    super.key,
    required this.initials,
    this.selectedImage,
    this.currentAvatarUrl,
    required this.onPickImage,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageWidget;
    if (selectedImage != null) {
      imageWidget = ClipOval(
        child: Image.file(
          selectedImage!,
          width: 96,
          height: 96,
          fit: BoxFit.cover,
        ),
      );
    } else if (currentAvatarUrl != null && currentAvatarUrl!.isNotEmpty) {
      imageWidget = CircleAvatar(
        radius: 48,
        backgroundColor: AppColors.surfaceContainerLow,
        backgroundImage: NetworkImage(currentAvatarUrl!),
        onBackgroundImageError: (error, stackTrace) {},
      );
    } else {
      imageWidget = CircleAvatar(
        radius: 48,
        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
        child: Text(
          initials,
          style: AppTypography.headline.copyWith(
            color: AppColors.primary,
            fontSize: 36,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onPickImage,
      child: Stack(
        children: [
          imageWidget,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 2),
              ),
              child: const Icon(
                Icons.camera_alt,
                color: AppColors.onPrimary,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
