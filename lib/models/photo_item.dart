import 'dart:typed_data';
import 'package:photo_manager/photo_manager.dart';

/// Represents a single photo from the device gallery.
class PhotoItem {
  final AssetEntity asset;
  Uint8List? thumbnail;
  bool isMarkedForDeletion;

  PhotoItem({
    required this.asset,
    this.thumbnail,
    this.isMarkedForDeletion = false,
  });

  String get id => asset.id;
  DateTime get createDate => asset.createDateTime;
  int get width => asset.width;
  int get height => asset.height;

  /// Human-readable resolution label.
  String get fileSizeLabel => '$width×$height';

  /// Load the thumbnail bytes (cached after first call).
  Future<Uint8List?> loadThumbnail({int width = 400, int height = 400}) async {
    thumbnail ??= await asset.thumbnailDataWithSize(
      ThumbnailSize(width, height),
    );
    return thumbnail;
  }

  /// Load the full-resolution image file.
  Future<Uint8List?> loadFullImage() async {
    final file = await asset.originFile;
    return file?.readAsBytesSync();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoItem && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
