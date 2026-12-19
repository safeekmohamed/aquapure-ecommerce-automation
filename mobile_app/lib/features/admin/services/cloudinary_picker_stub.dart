import 'picked_image_file.dart';

/// Non-web fallback: file input picker is available on Flutter Web.
Future<PickedImageFile?> pickImageFromDevice() async {
  throw UnsupportedError(
    'Direct file picker is supported on Web. Paste a direct image URL below or open the Admin Panel in Chrome/Web.',
  );
}
