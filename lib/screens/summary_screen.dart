import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/swipe_provider.dart';
import '../providers/photo_provider.dart';
import '../theme/app_theme.dart';

class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key});

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _countController;
  late Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _countController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeIn = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);

    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      _countController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _countController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final swipeState = ref.watch(swipeProvider);
    final kept = swipeState.keptPhotos.length;
    final deleted = swipeState.deletedPhotos.length;
    final total = kept + deleted;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SafeArea(
          child: FadeTransition(
            opacity: _fadeIn,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // Celebration icon
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.keepGreen.withValues(alpha: 0.3),
                            AppColors.accent.withValues(alpha: 0.3),
                          ],
                        ),
                      ),
                      child: const Icon(
                        Icons.celebration_rounded,
                        size: 48,
                        color: AppColors.keepGreen,
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  Text(
                    'All Done!',
                    style: Theme.of(context).textTheme.displayLarge,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'You sorted through $total photos',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(fontSize: 16),
                  ),

                  const SizedBox(height: 48),

                  // Stats cards
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.check_rounded,
                          label: 'Kept',
                          count: kept,
                          color: AppColors.keepGreen,
                          animation: _countController,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.delete_outline_rounded,
                          label: 'Deleted',
                          count: deleted,
                          color: AppColors.deleteRed,
                          animation: _countController,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Percentage bar
                  if (total > 0)
                    AnimatedBuilder(
                      animation: _countController,
                      builder: (context, _) {
                        final progress = _countController.value;
                        final keptPercent = (kept / total * 100).round();
                        return Column(
                          children: [
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: AppColors.cardBg,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Row(
                                  children: [
                                    Flexible(
                                      flex: (kept * progress).round().clamp(
                                        1,
                                        999,
                                      ),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              AppColors.keepGreen,
                                              AppColors.keepGreen.withValues(
                                                alpha: 0.7,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (deleted > 0)
                                      Flexible(
                                        flex: (deleted * progress)
                                            .round()
                                            .clamp(1, 999),
                                        child: Container(
                                          color: AppColors.deleteRed.withValues(
                                            alpha: 0.6,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Kept $keptPercent% of your photos',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        );
                      },
                    ),

                  const Spacer(flex: 2),

                  // Done button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        ref.read(swipeProvider.notifier).reset();
                        ref.read(photoProvider.notifier).loadPhotos();
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                      },
                      child: const Text('Done', style: TextStyle(fontSize: 17)),
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;
  final Animation<double> animation;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final displayCount = (count * animation.value).round();
              return Text(
                '$displayCount',
                style: TextStyle(
                  color: color,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
