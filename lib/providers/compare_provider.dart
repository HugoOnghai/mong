import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/photo_item.dart';

/// State for compare mode (4-photo grid selection).
class CompareState {
  final List<PhotoItem> currentGroup;
  final Set<String> selectedForDeletion;
  final int currentGroupIndex;
  final List<List<PhotoItem>> allGroups;

  const CompareState({
    this.currentGroup = const [],
    this.selectedForDeletion = const {},
    this.currentGroupIndex = 0,
    this.allGroups = const [],
  });

  int get deleteCount => selectedForDeletion.length;
  bool get hasSelection => selectedForDeletion.isNotEmpty;

  bool isSelectedForDeletion(PhotoItem photo) =>
      selectedForDeletion.contains(photo.id);

  bool get hasMoreGroups =>
      allGroups.isNotEmpty && currentGroupIndex < allGroups.length - 1;

  CompareState copyWith({
    List<PhotoItem>? currentGroup,
    Set<String>? selectedForDeletion,
    int? currentGroupIndex,
    List<List<PhotoItem>>? allGroups,
  }) {
    return CompareState(
      currentGroup: currentGroup ?? this.currentGroup,
      selectedForDeletion: selectedForDeletion ?? this.selectedForDeletion,
      currentGroupIndex: currentGroupIndex ?? this.currentGroupIndex,
      allGroups: allGroups ?? this.allGroups,
    );
  }
}

class CompareNotifier extends StateNotifier<CompareState> {
  CompareNotifier() : super(const CompareState());

  /// Initialize compare mode with photo groups.
  void setGroups(List<List<PhotoItem>> groups) {
    if (groups.isEmpty) return;
    state = CompareState(
      allGroups: groups,
      currentGroup: groups.first,
      currentGroupIndex: 0,
    );
  }

  /// Toggle a photo's deletion selection.
  void toggleSelection(PhotoItem photo) {
    final updated = Set<String>.from(state.selectedForDeletion);
    if (updated.contains(photo.id)) {
      updated.remove(photo.id);
    } else {
      updated.add(photo.id);
    }
    state = state.copyWith(selectedForDeletion: updated);
  }

  /// Get the photos marked for deletion in the current group.
  List<PhotoItem> getPhotosToDelete() {
    return state.currentGroup
        .where((p) => state.selectedForDeletion.contains(p.id))
        .toList();
  }

  /// Move to the next group after confirming.
  void nextGroup() {
    if (!state.hasMoreGroups) return;
    final nextIdx = state.currentGroupIndex + 1;
    state = state.copyWith(
      currentGroupIndex: nextIdx,
      currentGroup: state.allGroups[nextIdx],
      selectedForDeletion: {},
    );
  }

  /// Clear all selections.
  void clearSelections() {
    state = state.copyWith(selectedForDeletion: {});
  }

  /// Reset compare mode.
  void reset() {
    state = const CompareState();
  }
}

final compareProvider = StateNotifierProvider<CompareNotifier, CompareState>(
  (ref) => CompareNotifier(),
);
