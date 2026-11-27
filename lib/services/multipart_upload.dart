import 'dart:typed_data';

import 'package:http/http.dart' as http;

Future<http.MultipartFile> createMultipartFile({
  required String? path,
  required String filename,
  Stream<Uint8List>? fileStream,
  int? fileLength,
}) async {
  if (fileStream != null) {
    if (fileLength == null || fileLength < 0) {
      throw ArgumentError.value(fileLength, 'fileLength');
    }
    return http.MultipartFile(
      'file',
      fileStream,
      fileLength,
      filename: filename,
    );
  }
  if (path == null || path.isEmpty) {
    throw ArgumentError('The selected file has no readable source.');
  }
  return http.MultipartFile.fromPath('file', path, filename: filename);
}
