import 'package:image_picker/image_picker.dart';

import '../errors/failures.dart';

/// Low-level wrapper over `image_picker` for attaching screenshots, images, and videos.
class MediaService {
  MediaService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Opens the Android Photo Picker / gallery to select multiple screenshots/images.
  Future<List<String>> pickGalleryImages({int imageQuality = 85}) async {
    try {
      final files = await _picker.pickMultiImage(imageQuality: imageQuality);
      return files.map((file) => file.path).toList();
    } catch (e) {
      throw StorageFailure(
        message: 'Unable to select images from device gallery.',
        cause: e,
      );
    }
  }

  /// Captures a single photo using the device camera.
  Future<String?> captureFromCamera({int imageQuality = 85}) async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: imageQuality,
      );
      return file?.path;
    } catch (e) {
      throw StorageFailure(
        message: 'Unable to capture image from camera.',
        cause: e,
      );
    }
  }

  /// Picks a screen recording or video clip from the device gallery.
  Future<String?> pickVideoFromGallery() async {
    try {
      final file = await _picker.pickVideo(source: ImageSource.gallery);
      return file?.path;
    } catch (e) {
      throw StorageFailure(
        message: 'Unable to select video from device gallery.',
        cause: e,
      );
    }
  }
}
