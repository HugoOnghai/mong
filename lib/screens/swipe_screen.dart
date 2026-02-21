import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/photo_item.dart';
import '../providers/photo_provider.dart';
import '../providers/swipe_provider.dart';
import '../theme/app_theme.dart';
import '../utils/photo_utils.dart';
import '../widgets/photo_card.dart';
import '../widgets/swipe_overlay.dart';
import '../widgets/undo_snackbar.dart';
import 'compare_screen.dart';
import 'summary_screen.dart';

class SwipeScreen extends ConsumerStatefulWidget {
  const SwipeScreen({super.key});

  @override
  ConsumerState<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends ConsumerState<SwipeScreen>
    with TickerProviderStateMixin {
  final CardSwiperController _swiperController = CardSwiperController();
  double _dragProgress = 0.0;
  late AnimationController _counterAnim;

  @override
  void initState() {
    super.initState();
    _counterAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    // Load photos on first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(photoProvider.notifier).loadPhotos();
    });
  }

  @override
  void dispose() {
    _swiperController.dispose();
    _counterAnim.dispose();
    super.dispose();
  }

  void _onSwipeCompleted(
    int previousIndex,
    int? currentIndex,
    CardSwiperDirection direction,
  ) {
    final photos = ref.read(photoProvider).photos;
    if (previousIndex >= photos.length) return;
    final photo = photos[previousIndex];

    if (direction == CardSwiperDirection.right) {
      ref.read(swipeProvider.notifier).keepPhoto(photo);
      HapticFeedback.lightImpact();
    } else if (direction == CardSwiperDirection.left) {
      ref.read(swipeProvider.notifier).deletePhoto(photo, previousIndex);
      HapticFeedback.mediumImpact();
      _showUndoSnackbar();
    }

    _counterAnim.forward(from: 0);
    setState(() => _dragProgress = 0);

    // Check if finished
    final swipeState = ref.read(swipeProvider);
    if (swipeState.isFinished) {
      _navigateToSummary();
    }

    // Pre-load more photos if running low
    if (currentIndex != null && photos.length - currentIndex < 10) {
      ref.read(photoProvider.notifier).loadMore();
    }
  }

  void _showUndoSnackbar() {
    UndoSnackbar.show(
      context,
      onUndo: () {
        final success = ref.read(swipeProvider.notifier).undoLastDeletion();
        if (success) {
          HapticFeedback.lightImpact();
          // Trigger swiper rebuild
          setState(() {});
        }
      },
    );
  }

  void _navigateToSummary() {
    ref.read(swipeProvider.notifier).finalizeAll();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const SummaryScreen(),
        transitionsBuilder: (_, anim, _, child) {
          return FadeTransition(opacity: anim, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void _navigateToCompare() {
    final photos = ref.read(photoProvider).photos;
    final swipeState = ref.read(swipeProvider);

    // Get remaining un-swiped photos
    final remaining = photos.sublist(
      swipeState.currentIndex.clamp(0, photos.length),
    );

    if (remaining.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Need at least 2 photos for compare mode'),
        ),
      );
      return;
    }

    final groups = PhotoUtils.groupByTimeSimilarity(remaining);
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CompareScreen(groups: groups)));
  }

  @override
  Widget build(BuildContext context) {
    final photoState = ref.watch(photoProvider);
    final swipeState = ref.watch(swipeProvider);
    final photos = photoState.photos;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // Top bar
              _buildTopBar(swipeState, photos.length),

              // Card stack
              Expanded(child: _buildCardArea(photoState, swipeState, photos)),

              // Action buttons
              _buildActionButtons(),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(SwipeState swipeState, int totalPhotos) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          // Stats
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mong',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 2),
              AnimatedBuilder(
                animation: _counterAnim,
                builder: (context, child) {
                  return Text(
                    '${swipeState.totalProcessed} / $totalPhotos photos',
                    style: Theme.of(context).textTheme.bodyMedium,
                  );
                },
              ),
            ],
          ),

          const Spacer(),

          // Keep / Delete counters
          _CounterChip(
            icon: Icons.check_rounded,
            count: swipeState.keptPhotos.length,
            color: AppColors.keepGreen,
          ),
          const SizedBox(width: 8),
          _CounterChip(
            icon: Icons.close_rounded,
            count: swipeState.deletedPhotos.length,
            color: AppColors.deleteRed,
          ),
          const SizedBox(width: 8),

          // Compare mode toggle
          IconButton(
            onPressed: _navigateToCompare,
            icon: const Icon(Icons.grid_view_rounded),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardArea(
    PhotoState photoState,
    SwipeState swipeState,
    List<PhotoItem> photos,
  ) {
    if (photoState.isLoading && photos.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    if (photoState.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: AppColors.deleteRed,
            ),
            const SizedBox(height: 16),
            Text(
              photoState.error!,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.read(photoProvider.notifier).loadPhotos(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (photos.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 64,
              color: AppColors.secondaryText.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No photos found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Take some photos and come back!',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    final startIndex = swipeState.currentIndex.clamp(0, photos.length);
    final remaining = photos.length - startIndex;

    if (remaining <= 0) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 64,
              color: AppColors.keepGreen,
            ),
            const SizedBox(height: 16),
            Text('All done!', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _navigateToSummary,
              child: const Text('View Summary'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Stack(
        children: [
          CardSwiper(
            controller: _swiperController,
            cardsCount: remaining,
            numberOfCardsDisplayed: remaining.clamp(1, 3),
            backCardOffset: const Offset(0, -30),
            scale: 0.95,
            padding: EdgeInsets.zero,
            allowedSwipeDirection: const AllowedSwipeDirection.symmetric(
              horizontal: true,
            ),
            onSwipe: (prev, curr, dir) {
              _onSwipeCompleted(startIndex + prev, curr, dir);
              return true;
            },
            onSwipeDirectionChange: (horizontalDirection, verticalDirection) {
              setState(() {
                if (horizontalDirection == CardSwiperDirection.right) {
                  _dragProgress = 0.5;
                } else if (horizontalDirection == CardSwiperDirection.left) {
                  _dragProgress = -0.5;
                } else {
                  _dragProgress = 0;
                }
              });
            },
            onEnd: () {
              _navigateToSummary();
            },
            cardBuilder:
                (context, index, percentThresholdX, percentThresholdY) {
                  final photoIndex = startIndex + index;
                  if (photoIndex >= photos.length) {
                    return const SizedBox.shrink();
                  }
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      PhotoCard(photo: photos[photoIndex]),
                      if (index == 0) SwipeOverlay(dragProgress: _dragProgress),
                    ],
                  );
                },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Delete button
          _ActionButton(
            icon: Icons.close_rounded,
            color: AppColors.deleteRed,
            size: 64,
            onTap: () {
              _swiperController.swipe(CardSwiperDirection.left);
            },
          ),

          // Keep button
          _ActionButton(
            icon: Icons.check_rounded,
            color: AppColors.keepGreen,
            size: 64,
            onTap: () {
              _swiperController.swipe(CardSwiperDirection.right);
            },
          ),
        ],
      ),
    );
  }
}

class _CounterChip extends StatelessWidget {
  final IconData icon;
  final int count;
  final Color color;

  const _CounterChip({
    required this.icon,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.cardBg,
          border: Border.all(color: color.withValues(alpha: 0.4), width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.2),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: size * 0.45),
      ),
    );
  }
}
