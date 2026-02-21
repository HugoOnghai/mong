import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/photo_item.dart';
import '../utils/photo_utils.dart';
import 'photo_provider.dart';

/// Represents a pending deletion that can be undone.
class PendingDeletion {
  final PhotoItem photo;
  final int originalIndex;
  final Timer timer;

  PendingDeletion({
    required this.photo,
    required this.originalIndex,
    required this.timer,
  });
}

/// State for the swipe interaction.
class SwipeState {
  final int currentIndex;
  final List<PhotoItem> keptPhotos;
  final List<PhotoItem> deletedPhotos;
  final PendingDeletion? pendingDeletion;
  final bool isFinished;

  const SwipeState({
    this.currentIndex = 0,
    this.keptPhotos = const [],
    this.deletedPhotos = const [],
    this.pendingDeletion,
    this.isFinished = false,
  });

  int get totalProcessed => keptPhotos.length + deletedPhotos.length;

  SwipeState copyWith({
    int? currentIndex,
    List<PhotoItem>? keptPhotos,
    List<PhotoItem>? deletedPhotos,
    PendingDeletion? pendingDeletion,
    bool clearPending = false,
    bool? isFinished,
  }) {
    return SwipeState(
      currentIndex: currentIndex ?? this.currentIndex,
      keptPhotos: keptPhotos ?? this.keptPhotos,
      deletedPhotos: deletedPhotos ?? this.deletedPhotos,
      pendingDeletion: clearPending
          ? null
          : (pendingDeletion ?? this.pendingDeletion),
      isFinished: isFinished ?? this.isFinished,
    );
  }
}

class SwipeNotifier extends StateNotifier<SwipeState> {
  final Ref ref;
  static const undoDuration = Duration(seconds: 5);

  SwipeNotifier(this.ref) : super(const SwipeState());

  /// Called when the user swipes right (keep).
  void keepPhoto(PhotoItem photo) {
    _finalizePendingDeletion();
    state = state.copyWith(
      keptPhotos: [...state.keptPhotos, photo],
      currentIndex: state.currentIndex + 1,
    );
    _checkIfFinished();
  }

  /// Called when the user swipes left (delete).
  void deletePhoto(PhotoItem photo, int indexInStack) {
    _finalizePendingDeletion();

    final timer = Timer(undoDuration, () {
      _commitDeletion(photo);
    });

    state = state.copyWith(
      pendingDeletion: PendingDeletion(
        photo: photo,
        originalIndex: indexInStack,
        timer: timer,
      ),
      currentIndex: state.currentIndex + 1,
    );
    _checkIfFinished();
  }

  /// Undo the last pending deletion.
  bool undoLastDeletion() {
    final pending = state.pendingDeletion;
    if (pending == null) return false;

    pending.timer.cancel();

    // Re-insert the photo back into the photo provider
    ref
        .read(photoProvider.notifier)
        .insertPhoto(pending.photo, pending.originalIndex);

    state = state.copyWith(
      clearPending: true,
      currentIndex: state.currentIndex > 0 ? state.currentIndex - 1 : 0,
    );
    return true;
  }

  /// Commit a pending deletion permanently.
  void _commitDeletion(PhotoItem photo) {
    PhotoUtils.deletePhotos([photo]);
    ref.read(photoProvider.notifier).removePhoto(photo);
    state = state.copyWith(
      deletedPhotos: [...state.deletedPhotos, photo],
      clearPending: true,
    );
  }

  /// Finalize any pending deletion before processing a new swipe.
  void _finalizePendingDeletion() {
    final pending = state.pendingDeletion;
    if (pending != null) {
      pending.timer.cancel();
      _commitDeletion(pending.photo);
    }
  }

  /// Finalize all remaining pending deletions (called when leaving screen).
  void finalizeAll() {
    _finalizePendingDeletion();
  }

  void _checkIfFinished() {
    final photos = ref.read(photoProvider).photos;
    if (state.currentIndex >= photos.length) {
      state = state.copyWith(isFinished: true);
    }
  }

  /// Reset the swiping session.
  void reset() {
    state.pendingDeletion?.timer.cancel();
    state = const SwipeState();
  }
}

final swipeProvider = StateNotifierProvider<SwipeNotifier, SwipeState>(
  (ref) => SwipeNotifier(ref),
);
