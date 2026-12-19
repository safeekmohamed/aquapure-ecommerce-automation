import 'dart:async';
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:typed_data';
import 'picked_image_file.dart';

/// Opens a browser `<input type="file" accept="image/*" />` picker and returns
/// the selected image bytes in memory (zero local server storage used).
Future<PickedImageFile?> pickImageFromDevice() {
  final completer = Completer<PickedImageFile?>();
  final input = html.FileUploadInputElement()
    ..accept = 'image/*'
    ..style.display = 'none';

  html.document.body?.append(input);

  void cleanup() {
    input.remove();
  }

  input.onChange.first.then((_) {
    final files = input.files;
    if (files == null || files.isEmpty) {
      cleanup();
      if (!completer.isCompleted) completer.complete(null);
      return;
    }

    final file = files.first;
    if (file.size > 10 * 1024 * 1024) {
      cleanup();
      if (!completer.isCompleted) {
        completer.completeError(
          Exception('Image size must be under 10 MB.'),
        );
      }
      return;
    }

    final reader = html.FileReader();
    reader.onLoadEnd.first.then((_) {
      cleanup();
      final result = reader.result;
      if (result is Uint8List) {
        if (!completer.isCompleted) {
          completer.complete(
            PickedImageFile(
              bytes: result,
              name: file.name,
              mimeType: file.type.isNotEmpty ? file.type : 'image/jpeg',
            ),
          );
        }
      } else if (result is ByteBuffer) {
        if (!completer.isCompleted) {
          completer.complete(
            PickedImageFile(
              bytes: Uint8List.view(result),
              name: file.name,
              mimeType: file.type.isNotEmpty ? file.type : 'image/jpeg',
            ),
          );
        }
      } else {
        if (!completer.isCompleted) {
          completer.completeError(
            Exception('Could not read the selected image file.'),
          );
        }
      }
    });

    reader.onError.first.then((_) {
      cleanup();
      if (!completer.isCompleted) {
        completer.completeError(Exception('Failed to read selected file.'));
      }
    });

    reader.readAsArrayBuffer(file);
  });

  // Detect cancel when window regains focus without firing onChange.
  html.window.onFocus.first.then((_) {
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (!completer.isCompleted &&
          (input.files == null || input.files!.isEmpty)) {
        cleanup();
        completer.complete(null);
      }
    });
  });

  input.click();
  return completer.future;
}
