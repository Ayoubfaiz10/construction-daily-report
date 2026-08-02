import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class ImageService {
  static const int targetMaxBytes = 300 * 1024; // 300 KB
  static const int startQuality = 80;
  static const int minQuality = 40;
  static const int qualityStep = 10;

  final ImagePicker _picker = ImagePicker();

  /// Captures a photo with the camera, compresses it to stay under 300 KB,
  /// saves it to the app's documents directory, and returns the local path.
  /// Returns `null` if the user cancels the capture.
  Future<String?> pickAndCompressImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.camera,
    );

    if (pickedFile == null) {
      return null;
    }

    final Directory docsDir = await getApplicationDocumentsDirectory();
    final String fileName =
        'report_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final String targetPath = path.join(docsDir.path, fileName);

    // Start at 80% quality and step down until the file fits under 300 KB.
    for (int quality = startQuality;
        quality >= minQuality;
        quality -= qualityStep) {
      final File existing = File(targetPath);
      if (await existing.exists()) {
        await existing.delete();
      }

      final XFile? result = await FlutterImageCompress.compressAndGetFile(
        pickedFile.path,
        targetPath,
        quality: quality,
      );

      if (result == null) {
        throw StateError('Image compression failed at quality $quality');
      }

      if (await existing.length() <= targetMaxBytes) {
        return result.path;
      }
    }

    return targetPath;
  }
}
