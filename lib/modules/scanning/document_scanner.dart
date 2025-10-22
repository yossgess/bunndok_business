import 'dart:io';

import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../utils/logger.dart';

/// Module for handling document scanning via camera
class DocumentScanner {
  /// Scan a document using the device camera
  Future<String?> scanDocument() async {
    try {
      // Check and request camera permission
      final bool hasPermission = await _checkCameraPermission();
      if (!hasPermission) {
        AppLogger.warning('Camera permission denied');
        throw CameraPermissionDeniedException();
      }

      AppLogger.info('Starting document scan...');

      // Launch the document scanner
      final List<String>? scannedImages = await CunningDocumentScanner.getPictures(
        noOfPages: 1,
        isGalleryImportAllowed: true,
      );

      if (scannedImages == null || scannedImages.isEmpty) {
        AppLogger.info('Document scan cancelled');
        return null;
      }

      final String scannedImagePath = scannedImages[0];
      AppLogger.info('Document scanned successfully: $scannedImagePath');

      // Copy to app's document directory for permanent storage
      final String savedPath = await _saveScannedImage(scannedImagePath);

      return savedPath;
    } catch (e, stackTrace) {
      AppLogger.error('Document scanning failed', e, stackTrace);
      rethrow;
    }
  }

  /// Check and request camera permission
  Future<bool> _checkCameraPermission() async {
    final PermissionStatus status = await Permission.camera.status;

    if (status.isGranted) {
      return true;
    }

    if (status.isDenied) {
      final PermissionStatus result = await Permission.camera.request();
      return result.isGranted;
    }

    if (status.isPermanentlyDenied) {
      // Open app settings
      await openAppSettings();
      return false;
    }

    return false;
  }

  /// Save scanned image to app's document directory
  Future<String> _saveScannedImage(String sourcePath) async {
    try {
      final Directory directory = await getApplicationDocumentsDirectory();
      final Directory scansDir = Directory('${directory.path}/scans');

      // Create scans directory if it doesn't exist
      if (!scansDir.existsSync()) {
        await scansDir.create(recursive: true);
      }

      // Generate unique filename
      final int timestamp = DateTime.now().millisecondsSinceEpoch;
      final String targetPath = '${scansDir.path}/scan_$timestamp.jpg';

      // Copy file
      final File sourceFile = File(sourcePath);
      await sourceFile.copy(targetPath);

      AppLogger.info('Scanned image saved to: $targetPath');

      return targetPath;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to save scanned image', e, stackTrace);
      rethrow;
    }
  }

  /// Delete a scanned image
  Future<void> deleteScannedImage(String imagePath) async {
    try {
      final File file = File(imagePath);
      if (file.existsSync()) {
        await file.delete();
        AppLogger.info('Deleted scanned image: $imagePath');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete scanned image', e, stackTrace);
    }
  }

  /// Get all scanned images
  Future<List<String>> getAllScannedImages() async {
    try {
      final Directory directory = await getApplicationDocumentsDirectory();
      final Directory scansDir = Directory('${directory.path}/scans');

      if (!scansDir.existsSync()) {
        return <String>[];
      }

      final List<FileSystemEntity> files = await scansDir.list().toList();
      return files
          .where((FileSystemEntity file) => file is File && file.path.endsWith('.jpg'))
          .map((FileSystemEntity file) => file.path)
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get scanned images', e, stackTrace);
      return <String>[];
    }
  }

  /// Clear all scanned images
  Future<void> clearAllScannedImages() async {
    try {
      final Directory directory = await getApplicationDocumentsDirectory();
      final Directory scansDir = Directory('${directory.path}/scans');

      if (scansDir.existsSync()) {
        await scansDir.delete(recursive: true);
        AppLogger.info('Cleared all scanned images');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear scanned images', e, stackTrace);
    }
  }
}

/// Exception thrown when camera permission is denied
class CameraPermissionDeniedException implements Exception {
  @override
  String toString() => 'Camera permission is required to scan documents';
}
