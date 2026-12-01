import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../errors/failures.dart';
import '../../shared/models/enums.dart';

/// Filesystem + validation helpers for document uploads (docs/08 "File
/// handling"): validate size/MIME/extension, manage temp files, keep
/// originals until confirmed upload.
class FileService {
  const FileService();

  /// Copies [source] into the app's private documents directory under a
  /// stable local name, returning the local path.
  Future<File> persistLocally(File source, String documentId) async {
    final dir = await _documentsDir();
    final ext = p.extension(source.path);
    final target = p.join(dir.path, '$documentId$ext');
    return source.copy(target);
  }

  /// Writes scanned/captured bytes to a temp file for OCR processing.
  Future<File> writeTemp(String name, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'ocr_$name'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<void> deleteQuietly(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {
      // Deleting a temp file is best-effort; never crash a flow over it.
    }
  }

  /// Validates a candidate upload. Returns a failure message or null.
  ///
  /// docs/02.C: enforce configurable size limits and validate the MIME type,
  /// not only the filename extension.
  ValidationFailure? validateUpload({
    required String fileName,
    required String mimeType,
    required int sizeBytes,
  }) {
    if (sizeBytes <= 0) {
      return const ValidationFailure(
        'That file looks empty — pick a valid file.',
      );
    }
    if (sizeBytes > AllowedFileTypes.maxBytes) {
      return ValidationFailure(
        'Files must be smaller than ${(AllowedFileTypes.maxBytes / (1024 * 1024)).round()} MB.',
        debugInfo: 'size=$sizeBytes',
      );
    }
    if (!AllowedFileTypes.mimes.contains(mimeType)) {
      return const ValidationFailure(
        'Supported formats: PDF, JPG, PNG, HEIC. Choose a different file.',
      );
    }
    final ext = p.extension(fileName).replaceFirst('.', '').toLowerCase();
    const allowedExt = {'pdf', 'jpg', 'jpeg', 'png', 'heic', 'heif', 'webp'};
    if (ext.isNotEmpty && !allowedExt.contains(ext)) {
      return ValidationFailure(
        '"$ext" files are not supported. Use PDF, JPG, PNG or HEIC.',
        debugInfo: 'ext=$ext mime=$mimeType',
      );
    }
    return null;
  }

  /// Best-effort MIME detection from extension + magic bytes.
  Future<String> detectMimeType(File file) async {
    final ext = p.extension(file.path).replaceFirst('.', '').toLowerCase();
    switch (ext) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'heic':
      case 'heif':
        return 'image/heic';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
    }
    // Magic-byte sniffing for extension-less files.
    try {
      final bytes = await file.openRead(0, 8).first;
      if (bytes.length >= 4 && bytes[0] == 0x25 && bytes[1] == 0x50) {
        return 'application/pdf';
      }
      if (bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
        return 'image/jpeg';
      }
      if (bytes.length >= 8 && bytes[0] == 0x89 && bytes[1] == 0x50) {
        return 'image/png';
      }
    } catch (_) {}
    return 'application/octet-stream';
  }

  Future<Directory> _documentsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'vault_files'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }
}
