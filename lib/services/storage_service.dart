import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/document_model.dart';
import '../utils/logger.dart';

/// Service for securely storing scanned documents
class StorageService {
  static const String _documentsKey = 'scanned_documents';
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  /// Save a scanned document securely
  Future<void> saveDocument(ScannedDocument document) async {
    try {
      AppLogger.info('Saving document: ${document.id}');

      // Get existing documents
      final List<ScannedDocument> documents = await getAllDocuments();

      // Add new document
      documents.add(document);

      // Save back to storage
      final List<Map<String, dynamic>> jsonList = documents.map((ScannedDocument doc) => doc.toJson()).toList();
      final String jsonString = jsonEncode(jsonList);

      await _secureStorage.write(key: _documentsKey, value: jsonString);

      AppLogger.info('Document saved successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to save document', e, stackTrace);
      rethrow;
    }
  }

  /// Get all saved documents
  Future<List<ScannedDocument>> getAllDocuments() async {
    try {
      final String? jsonString = await _secureStorage.read(key: _documentsKey);

      if (jsonString == null || jsonString.isEmpty) {
        return <ScannedDocument>[];
      }

      final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
      return jsonList
          .map((dynamic json) => ScannedDocument.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to retrieve documents', e, stackTrace);
      return <ScannedDocument>[];
    }
  }

  /// Get a specific document by ID
  Future<ScannedDocument?> getDocument(String id) async {
    try {
      final List<ScannedDocument> documents = await getAllDocuments();
      return documents.firstWhere(
        (ScannedDocument doc) => doc.id == id,
        orElse: () => throw Exception('Document not found'),
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get document: $id', e, stackTrace);
      return null;
    }
  }

  /// Delete a specific document
  Future<void> deleteDocument(String id) async {
    try {
      AppLogger.info('Deleting document: $id');

      final List<ScannedDocument> documents = await getAllDocuments();
      documents.removeWhere((ScannedDocument doc) => doc.id == id);

      final List<Map<String, dynamic>> jsonList = documents.map((ScannedDocument doc) => doc.toJson()).toList();
      final String jsonString = jsonEncode(jsonList);

      await _secureStorage.write(key: _documentsKey, value: jsonString);

      AppLogger.info('Document deleted successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete document', e, stackTrace);
      rethrow;
    }
  }

  /// Clear all documents
  Future<void> clearAllDocuments() async {
    try {
      AppLogger.warning('Clearing all documents');
      await _secureStorage.delete(key: _documentsKey);
      AppLogger.info('All documents cleared');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear documents', e, stackTrace);
      rethrow;
    }
  }

  /// Get document count
  Future<int> getDocumentCount() async {
    final List<ScannedDocument> documents = await getAllDocuments();
    return documents.length;
  }

  /// Export documents as JSON (for backup/sync)
  Future<String> exportDocuments() async {
    try {
      final List<ScannedDocument> documents = await getAllDocuments();
      final List<Map<String, dynamic>> jsonList = documents.map((ScannedDocument doc) => doc.toJson()).toList();
      return jsonEncode(jsonList);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to export documents', e, stackTrace);
      rethrow;
    }
  }

  /// Import documents from JSON
  Future<void> importDocuments(String jsonString) async {
    try {
      final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
      final List<ScannedDocument> documents = jsonList
          .map((dynamic json) => ScannedDocument.fromJson(json as Map<String, dynamic>))
          .toList();

      // Merge with existing documents
      final List<ScannedDocument> existingDocuments = await getAllDocuments();
      final List<ScannedDocument> allDocuments = <ScannedDocument>[...existingDocuments, ...documents];

      // Remove duplicates based on ID
      final Map<String, ScannedDocument> uniqueDocuments = <String, ScannedDocument>{};
      for (final ScannedDocument doc in allDocuments) {
        uniqueDocuments[doc.id] = doc;
      }

      // Save merged documents
      final List<Map<String, dynamic>> finalJsonList = uniqueDocuments.values.map((ScannedDocument doc) => doc.toJson()).toList();
      final String finalJsonString = jsonEncode(finalJsonList);

      await _secureStorage.write(key: _documentsKey, value: finalJsonString);

      AppLogger.info('Imported ${documents.length} documents');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to import documents', e, stackTrace);
      rethrow;
    }
  }
}
