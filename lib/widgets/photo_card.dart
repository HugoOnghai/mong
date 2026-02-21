import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/photo_item.dart';
import '../theme/app_theme.dart';
import '../utils/photo_utils.dart';

/// A single photo card widget for the swipe stack.
class PhotoCard extends StatelessWidget {
  final PhotoItem photo;
  final bool showMetadata;

  const PhotoCard({super.key, required this.photo, this.showMetadata = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Photo image
            FutureBuilder<Uint8List?>(
              future: photo.loadThumbnail(width: 800, height: 800),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    photo.thumbnail == null) {
                  return Container(
                    color: AppColors.cardBg,
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accent,
                        strokeWidth: 2,
                      ),
                    ),
                  );
                }

                final bytes = snapshot.data ?? photo.thumbnail;
                if (bytes == null) {
                  return Container(
                    color: AppColors.cardBg,
                    child: const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        size: 48,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  );
                }

                return Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                );
              },
            ),

            // Bottom gradient for metadata
            if (showMetadata)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.7),
                      ],
                    ),
                  ),
                ),
              ),

            // Metadata text
            if (showMetadata)
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          color: Colors.white70,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          PhotoUtils.formatRelativeDate(photo.createDate),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.photo_size_select_actual_outlined,
                          color: Colors.white70,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${photo.width} × ${photo.height}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
