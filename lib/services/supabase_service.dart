import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/document_model.dart';
import '../utils/logger.dart';

/// Service for Supabase cloud integration
class SupabaseService {
  static SupabaseClient? _client;
  static bool _initialized = false;

  // Supabase configuration
  static const String _supabaseUrl = 'https://ngrmtwhlzehyjqcdspqh.supabase.co';
  static const String _supabaseAnonKey = 
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5ncm10d2hsemVoeWpxY2RzcHFoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE1ODUzNTgsImV4cCI6MjA3NzE2MTM1OH0.sHvp7MmSZtsFa1FzAu_0nZLvzB1zWsVRDbSZevUQ_Yk';

  /// Initialize Supabase with default configuration
  static Future<void> initialize() async {
    if (_initialized) {
      AppLogger.warning('Supabase already initialized');
      return;
    }

    try {
      await Supabase.initialize(
        url: _supabaseUrl,
        anonKey: _supabaseAnonKey,
      );

      _client = Supabase.instance.client;
      _initialized = true;

      AppLogger.info('Supabase initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize Supabase', e, stackTrace);
      rethrow;
    }
  }

  /// Initialize Supabase with custom credentials
  static Future<void> initializeWithCredentials({
    required String url,
    required String anonKey,
  }) async {
    if (_initialized) {
      AppLogger.warning('Supabase already initialized');
      return;
    }

    try {
      await Supabase.initialize(
        url: url,
        anonKey: anonKey,
      );

      _client = Supabase.instance.client;
      _initialized = true;

      AppLogger.info('Supabase initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize Supabase', e, stackTrace);
      rethrow;
    }
  }

  /// Check if Supabase is initialized
  static bool get isInitialized => _initialized;

  /// Get Supabase client
  static SupabaseClient get client {
    if (!_initialized || _client == null) {
      throw Exception('Supabase not initialized. Call initialize() first.');
    }
    return _client!;
  }

  /// Upload scanned document to cloud
  /// TODO: Implement when backend is ready
  static Future<void> uploadDocument(ScannedDocument document) async {
    if (!_initialized) {
      AppLogger.warning('Supabase not initialized, skipping upload');
      return;
    }

    try {
      AppLogger.info('Uploading document to Supabase: ${document.id}');

      // TODO: Implement actual upload logic
      // Example:
      // await client
      //     .from('documents')
      //     .insert(document.toJson());

      // Upload image to storage
      // final imageFile = File(document.imagePath);
      // await client.storage
      //     .from('receipts')
      //     .upload('${document.id}.jpg', imageFile);

      AppLogger.info('Document uploaded successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to upload document', e, stackTrace);
      rethrow;
    }
  }

  /// Download documents from cloud
  /// TODO: Implement when backend is ready
  static Future<List<ScannedDocument>> downloadDocuments() async {
    if (!_initialized) {
      AppLogger.warning('Supabase not initialized, returning empty list');
      return <ScannedDocument>[];
    }

    try {
      AppLogger.info('Downloading documents from Supabase');

      // TODO: Implement actual download logic
      // Example:
      // final response = await client
      //     .from('documents')
      //     .select()
      //     .order('scan_date', ascending: false);
      //
      // return (response as List)
      //     .map((json) => ScannedDocument.fromJson(json))
      //     .toList();

      return <ScannedDocument>[];
    } catch (e, stackTrace) {
      AppLogger.error('Failed to download documents', e, stackTrace);
      return <ScannedDocument>[];
    }
  }

  /// Sync local documents with cloud
  /// TODO: Implement when backend is ready
  static Future<void> syncDocuments(List<ScannedDocument> localDocuments) async {
    if (!_initialized) {
      AppLogger.warning('Supabase not initialized, skipping sync');
      return;
    }

    try {
      AppLogger.info('Syncing ${localDocuments.length} documents with cloud');

      // TODO: Implement sync logic
      // 1. Get cloud documents
      // 2. Compare with local documents
      // 3. Upload new local documents
      // 4. Download new cloud documents
      // 5. Resolve conflicts

      AppLogger.info('Sync completed');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to sync documents', e, stackTrace);
      rethrow;
    }
  }

  /// Sign in user
  /// TODO: Implement authentication
  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    if (!_initialized) {
      throw Exception('Supabase not initialized');
    }

    try {
      AppLogger.info('Signing in user: $email');

      // TODO: Implement authentication
      // await client.auth.signInWithPassword(
      //   email: email,
      //   password: password,
      // );

      AppLogger.info('User signed in successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to sign in', e, stackTrace);
      rethrow;
    }
  }

  /// Sign out user
  static Future<void> signOut() async {
    if (!_initialized) {
      return;
    }

    try {
      AppLogger.info('Signing out user');

      // TODO: Implement sign out
      // await client.auth.signOut();

      AppLogger.info('User signed out successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to sign out', e, stackTrace);
      rethrow;
    }
  }

  /// Get current user
  static User? getCurrentUser() {
    if (!_initialized) {
      return null;
    }

    // TODO: Implement
    // return client.auth.currentUser;
    return null;
  }

  /// Check if user is authenticated
  static bool isAuthenticated() {
    return getCurrentUser() != null;
  }
}
