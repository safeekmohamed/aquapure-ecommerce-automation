import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'cloudinary_picker_stub.dart'
    if (dart.library.html) 'cloudinary_picker_web.dart' as platform_picker;
import 'picked_image_file.dart';

export 'picked_image_file.dart';

/// Direct browser/client-to-Cloudinary upload service.
/// Zero local server storage: only the returned `secure_url` is saved to Firestore.
class CloudinaryUploadService {
  CloudinaryUploadService._();

  static const String cloudName = 'ehljk2aw';
  static const String uploadPreset = 'zxx9qf1r';
  static const String folder = 'aquapure_catalog';
  static const String uploadUrl =
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload';

  static Future<PickedImageFile?> pickImage() {
    return platform_picker.pickImageFromDevice();
  }

  /// Uploads raw image [bytes] to Cloudinary and returns the hosted `secure_url`.
  static Future<String> uploadBytes({
    required Uint8List bytes,
    required String filename,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(uploadUrl))
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = folder
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename.isNotEmpty ? filename : 'product.jpg',
        ),
      );

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    Map<String, dynamic> payload = {};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        payload = decoded;
      }
    } catch (_) {
      // Handled by status check below.
    }

    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      final secureUrl = payload['secure_url'] as String?;
      if (secureUrl != null && secureUrl.isNotEmpty) {
        return secureUrl;
      }
    }

    final errorMap = payload['error'];
    final errorMsg = errorMap is Map ? errorMap['message'] : null;
    throw Exception(
      errorMsg?.toString() ??
          'Cloudinary upload failed (HTTP ${streamed.statusCode}).',
    );
  }
}
