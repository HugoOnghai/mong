import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Overlay widget that shows Keep (green) or Delete (red) indicator
/// as the user drags a card.
class SwipeOverlay extends StatelessWidget {
  final double dragProgress; // -1.0 (left/delete) to 1.0 (right/keep)

  const SwipeOverlay({super.key, required this.dragProgress});

  @override
  Widget build(BuildContext context) {
    final absProgress = dragProgress.abs().clamp(0.0, 1.0);
    final isKeep = dragProgress > 0;

    if (absProgress < 0.05) return const SizedBox.shrink();

    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: RadialGradient(
              center: isKeep ? Alignment.centerRight : Alignment.centerLeft,
              radius: 1.5,
              colors: [
                (isKeep ? AppColors.keepGreen : AppColors.deleteRed).withValues(
                  alpha: absProgress * 0.4,
                ),
                Colors.transparent,
              ],
            ),
          ),
          child: Center(
            child: Transform.rotate(
              angle: isKeep ? -0.2 : 0.2,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 100),
                opacity: absProgress > 0.2
                    ? (absProgress * 0.9).clamp(0.0, 1.0)
                    : 0.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isKeep ? AppColors.keepGreen : AppColors.deleteRed,
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isKeep ? 'KEEP' : 'DELETE',
                    style: TextStyle(
                      color: isKeep ? AppColors.keepGreen : AppColors.deleteRed,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
