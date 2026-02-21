import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/photo_item.dart';
import '../theme/app_theme.dart';

/// A 2x2 grid of photo cards for compare mode.
/// Users tap photos to mark them for deletion.
class CompareGrid extends StatelessWidget {
  final List<PhotoItem> photos;
  final Set<String> selectedForDeletion;
  final void Function(PhotoItem) onToggle;
  final void Function(PhotoItem)? onZoom;

  const CompareGrid({
    super.key,
    required this.photos,
    required this.selectedForDeletion,
    required this.onToggle,
    this.onZoom,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.75,
      ),
      itemCount: photos.length,
      itemBuilder: (context, index) {
        final photo = photos[index];
        final isSelected = selectedForDeletion.contains(photo.id);

        return GestureDetector(
          onTap: () => onToggle(photo),
          onLongPress: onZoom != null ? () => onZoom!(photo) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? AppColors.deleteRed : Colors.transparent,
                width: isSelected ? 3 : 0,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppColors.deleteRed.withValues(alpha: 0.3)
                      : Colors.black.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Photo
                  FutureBuilder<Uint8List?>(
                    future: photo.loadThumbnail(width: 400, height: 400),
                    builder: (context, snapshot) {
                      final bytes = snapshot.data ?? photo.thumbnail;
                      if (bytes == null) {
                        return Container(
                          color: AppColors.cardBg,
                          child: const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.accent,
                            ),
                          ),
                        );
                      }
                      return Image.memory(bytes, fit: BoxFit.cover);
                    },
                  ),

                  // Darkened overlay when selected
                  if (isSelected)
                    Container(color: Colors.black.withValues(alpha: 0.4)),

                  // Delete badge
                  if (isSelected)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppColors.deleteRed,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),

                  // "Kept" indicator when NOT selected
                  if (!isSelected)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.keepGreen.withValues(alpha: 0.8),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
