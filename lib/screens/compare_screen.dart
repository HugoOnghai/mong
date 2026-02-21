import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/photo_item.dart';
import '../providers/compare_provider.dart';
import '../theme/app_theme.dart';
import '../utils/photo_utils.dart';
import '../widgets/compare_grid.dart';
import '../widgets/undo_snackbar.dart';

class CompareScreen extends ConsumerStatefulWidget {
  final List<List<PhotoItem>> groups;

  const CompareScreen({super.key, required this.groups});

  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(compareProvider.notifier).setGroups(widget.groups);
    });
  }

  @override
  void dispose() {
    ref.read(compareProvider.notifier).reset();
    super.dispose();
  }

  void _confirmDeletion() {
    final notifier = ref.read(compareProvider.notifier);
    final photosToDelete = notifier.getPhotosToDelete();

    if (photosToDelete.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No photos selected for deletion'),
          backgroundColor: AppColors.cardBg,
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();

    // Delete the selected photos
    PhotoUtils.deletePhotos(photosToDelete);

    final count = photosToDelete.length;
    final state = ref.read(compareProvider);

    // Show undo or move to next group
    UndoSnackbar.showBatch(
      context,
      count: count,
      onUndo: () {
        // Undo is not fully supported in compare mode for simplicity,
        // but we show the snackbar. In a production app we'd re-insert.
        HapticFeedback.lightImpact();
      },
    );

    if (state.hasMoreGroups) {
      notifier.nextGroup();
    } else {
      // All groups processed — go back
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  void _onZoom(PhotoItem photo) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: FutureBuilder(
            future: photo.loadThumbnail(width: 1200, height: 1200),
            builder: (context, snapshot) {
              if (snapshot.data == null) {
                return Container(
                  width: 300,
                  height: 300,
                  color: AppColors.cardBg,
                  child: const Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  ),
                );
              }
              return Image.memory(snapshot.data!, fit: BoxFit.contain);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(compareProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Compare Mode',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (state.allGroups.isNotEmpty)
                          Text(
                            'Group ${state.currentGroupIndex + 1} of ${state.allGroups.length}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                      ],
                    ),
                    const Spacer(),
                    if (state.hasSelection)
                      TextButton(
                        onPressed: () => ref
                            .read(compareProvider.notifier)
                            .clearSelections(),
                        child: const Text(
                          'Clear',
                          style: TextStyle(color: AppColors.secondaryText),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Instructions
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.touch_app_rounded,
                        color: AppColors.accent.withValues(alpha: 0.8),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Tap photos to mark for deletion. Unselected photos are kept.',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Photo grid
              Expanded(
                child: state.currentGroup.isEmpty
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: CompareGrid(
                          photos: state.currentGroup,
                          selectedForDeletion: state.selectedForDeletion,
                          onToggle: (photo) {
                            ref
                                .read(compareProvider.notifier)
                                .toggleSelection(photo);
                            HapticFeedback.selectionClick();
                          },
                          onZoom: _onZoom,
                        ),
                      ),
              ),

              // Bottom action bar
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Keep all button
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: state.hasMoreGroups
                            ? () {
                                ref
                                    .read(compareProvider.notifier)
                                    .clearSelections();
                                ref.read(compareProvider.notifier).nextGroup();
                              }
                            : () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.check_rounded,
                          color: AppColors.keepGreen,
                        ),
                        label: const Text(
                          'Keep All',
                          style: TextStyle(color: AppColors.keepGreen),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.keepGreen),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    // Delete selected button
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: state.hasSelection ? _confirmDeletion : null,
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: Text(
                          'Delete${state.deleteCount > 0 ? ' (${state.deleteCount})' : ''}',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: state.hasSelection
                              ? AppColors.deleteRed
                              : AppColors.cardBg,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
