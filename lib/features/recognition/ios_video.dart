import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_compress/video_compress.dart';

class ImportedVideo {
  const ImportedVideo(this.path, this.thumbnail, this.width, this.height);

  final String path;
  final Uint8List thumbnail;
  final double width;
  final double height;
}

Future<ImportedVideo?> pickAnalysisVideo() async {
  final selection = await ImagePicker().pickVideo(source: ImageSource.gallery);
  if (selection == null) return null;

  String? exportPath;
  var ready = false;
  try {
    final original = await VideoCompress.getMediaInfo(selection.path)
        .timeout(const Duration(seconds: 15));
    final duration = original.duration ?? 0;
    if (!duration.isFinite || duration <= 0) {
      throw const FormatException('Invalid video duration');
    }
    // iOS uses duration as the number of seconds retained.
    final result = await VideoCompress.compressVideo(
      selection.path,
      quality: VideoQuality.Res1280x720Quality,
      includeAudio: false,
      duration: duration > 10000 ? 10 : null,
    );
    exportPath = result?.path;
    final width = result?.width ?? 0;
    final height = result?.height ?? 0;
    if (exportPath == null ||
        exportPath == selection.path ||
        width <= 0 ||
        height <= 0) {
      throw const FormatException('Invalid video export');
    }

    // Use the actual exported frame to match the server's video coordinates.
    final thumbnail = await VideoCompress.getByteThumbnail(
      exportPath,
      quality: 85,
      position: (duration ~/ 2000).clamp(0, 4),
    ).timeout(const Duration(seconds: 15));
    if (thumbnail == null || thumbnail.isEmpty) {
      throw const FormatException('Missing video thumbnail');
    }

    ready = true;
    return ImportedVideo(
        exportPath, thumbnail, width.toDouble(), height.toDouble());
  } finally {
    if (!ready && exportPath != null) await deleteVideoCopy(exportPath);
    await deleteVideoCopy(selection.path);
  }
}

Future<void> deleteVideoCopy(String path) async {
  try {
    await File(path).delete();
  } on FileSystemException {
    // iOS may already have cleared the temporary file.
  }
}
