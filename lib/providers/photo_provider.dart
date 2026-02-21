import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import '../models/photo_item.dart';

/// State for the photo gallery.
class PhotoState {
  final List<PhotoItem> photos;
  final bool isLoading;
  final bool hasMore;
  final int currentPage;
  final String? error;

  const PhotoState({
    this.photos = const [],
    this.isLoading = false,
    this.hasMore = true,
    this.currentPage = 0,
    this.error,
  });

  PhotoState copyWith({
    List<PhotoItem>? photos,
    bool? isLoading,
    bool? hasMore,
    int? currentPage,
    String? error,
  }) {
    return PhotoState(
      photos: photos ?? this.photos,
      isLoading: isLoading ?? this.isLoading,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      error: error,
    );
  }
}

class PhotoNotifier extends StateNotifier<PhotoState> {
  static const _pageSize = 50;

  PhotoNotifier() : super(const PhotoState());

  /// Load the initial batch of photos.
  Future<void> loadPhotos() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);

    try {
      final albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        filterOption: FilterOptionGroup(
          orders: [
            const OrderOption(type: OrderOptionType.createDate, asc: false),
          ],
        ),
      );

      if (albums.isEmpty) {
        state = state.copyWith(isLoading: false, hasMore: false);
        return;
      }

      // Use the "All" / "Recent" album (usually at index 0)
      final allAlbum = albums.first;
      final assets = await allAlbum.getAssetListPaged(page: 0, size: _pageSize);

      final items = assets.map((a) => PhotoItem(asset: a)).toList();
      state = state.copyWith(
        photos: items,
        isLoading: false,
        hasMore: assets.length >= _pageSize,
        currentPage: 0,
      );

      // Pre-load thumbnails for the first few cards
      _preloadThumbnails(items.take(5).toList());
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load photos: $e',
      );
    }
  }

  /// Load the next page of photos.
  Future<void> loadMore() async {
    if (state.isLoading || !state.hasMore) return;
    state = state.copyWith(isLoading: true);

    try {
      final albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
      );
      if (albums.isEmpty) return;

      final nextPage = state.currentPage + 1;
      final assets = await albums.first.getAssetListPaged(
        page: nextPage,
        size: _pageSize,
      );

      final newItems = assets.map((a) => PhotoItem(asset: a)).toList();
      state = state.copyWith(
        photos: [...state.photos, ...newItems],
        isLoading: false,
        hasMore: assets.length >= _pageSize,
        currentPage: nextPage,
      );

      _preloadThumbnails(newItems.take(5).toList());
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

  /// Remove a photo from the loaded list (after confirmed deletion).
  void removePhoto(PhotoItem photo) {
    state = state.copyWith(
      photos: state.photos.where((p) => p.id != photo.id).toList(),
    );
  }

  /// Re-insert a photo at a given index (for undo).
  void insertPhoto(PhotoItem photo, int index) {
    final updated = List<PhotoItem>.from(state.photos);
    if (index >= updated.length) {
      updated.add(photo);
    } else {
      updated.insert(index, photo);
    }
    state = state.copyWith(photos: updated);
  }

  Future<void> _preloadThumbnails(List<PhotoItem> items) async {
    for (final item in items) {
      await item.loadThumbnail();
    }
  }
}

final photoProvider = StateNotifierProvider<PhotoNotifier, PhotoState>(
  (ref) => PhotoNotifier(),
);
