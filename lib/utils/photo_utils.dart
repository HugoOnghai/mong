import 'package:photo_manager/photo_manager.dart';
import '../models/photo_item.dart';

class PhotoUtils {
  /// Permanently delete a list of photos from the device.
  /// Returns the IDs that were successfully deleted.
  static Future<List<String>> deletePhotos(List<PhotoItem> photos) async {
    if (photos.isEmpty) return [];
    final ids = photos.map((p) => p.asset.id).toList();
    final result = await PhotoManager.editor.deleteWithIds(ids);
    return result;
  }

  /// Format a date relative to now.
  static String formatRelativeDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
    return '${(diff.inDays / 365).floor()}y ago';
  }

  /// Format file size in bytes to a human-readable string.
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Group photos by time proximity (for compare mode).
  /// Returns groups of photos taken within [windowMinutes] of each other.
  static List<List<PhotoItem>> groupByTimeSimilarity(
    List<PhotoItem> photos, {
    int windowMinutes = 5,
    int groupSize = 4,
  }) {
    if (photos.isEmpty) return [];

    // Sort by creation date
    final sorted = List<PhotoItem>.from(photos)
      ..sort((a, b) => a.createDate.compareTo(b.createDate));

    final groups = <List<PhotoItem>>[];
    var currentGroup = <PhotoItem>[sorted.first];

    for (var i = 1; i < sorted.length; i++) {
      final diff = sorted[i].createDate
          .difference(sorted[i - 1].createDate)
          .inMinutes;
      if (diff <= windowMinutes && currentGroup.length < groupSize) {
        currentGroup.add(sorted[i]);
      } else {
        groups.add(currentGroup);
        currentGroup = [sorted[i]];
      }
    }
    groups.add(currentGroup);

    // Pad smaller groups up to groupSize by pulling from the next group
    final result = <List<PhotoItem>>[];
    final remaining = groups.expand((g) => g).toList();

    while (remaining.length >= groupSize) {
      result.add(remaining.sublist(0, groupSize));
      remaining.removeRange(0, groupSize);
    }
    if (remaining.isNotEmpty) {
      result.add(remaining);
    }

    return result;
  }
}
