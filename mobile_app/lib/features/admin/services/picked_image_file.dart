import 'dart:typed_data';

/// Represents an image selected directly by the admin user.
class PickedImageFile {
  final Uint8List bytes;
  final String name;
  final String mimeType;

  const PickedImageFile({
    required this.bytes,
    required this.name,
    this.mimeType = 'image/jpeg',
  });
}
