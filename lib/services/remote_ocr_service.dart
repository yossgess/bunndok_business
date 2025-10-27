import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../models/ocr_job_model.dart';
import '../utils/logger.dart';
import 'supabase_service.dart';

/// Service for remote OCR processing using desktop worker
class RemoteOcrService {
  static const String _storageOcrBucket = 'ocr-images';
  static const String _ocrJobsTable = 'ocr_jobs';
  static const Duration _pollingInterval = Duration(seconds: 2);
  static const Duration _maxWaitTime = Duration(minutes: 5);

  /// Submit an image for OCR processing
  /// Returns the job ID
  Future<String> submitOcrJob(String imagePath) async {
    try {
      AppLogger.info('Submitting OCR job for: $imagePath');

      // 1. Upload image to Supabase Storage
      final String imageUrl = await _uploadImage(imagePath);
      AppLogger.info('Image uploaded to: $imageUrl');

      // 2. Create OCR job in database
      final String imageName = path.basename(imagePath);
      final Map<String, dynamic> jobData = {
        'image_url': imageUrl,
        'image_name': imageName,
        'status': OcrJobStatus.pending.name,
      };

      final response = await SupabaseService.client
          .from(_ocrJobsTable)
          .insert(jobData)
          .select()
          .single();

      final String jobId = response['id'] as String;
      AppLogger.info('OCR job created with ID: $jobId');

      return jobId;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to submit OCR job', e, stackTrace);
      rethrow;
    }
  }

  /// Upload image to Supabase Storage
  Future<String> _uploadImage(String imagePath) async {
    try {
      final File imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        throw Exception('Image file not found: $imagePath');
      }

      // Generate unique filename with timestamp
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String extension = path.extension(imagePath);
      final String fileName = '$timestamp$extension';

      // Read file bytes
      final Uint8List fileBytes = await imageFile.readAsBytes();

      // Upload to Supabase Storage
      await SupabaseService.client.storage
          .from(_storageOcrBucket)
          .uploadBinary(
            fileName,
            fileBytes,
            fileOptions: const supabase.FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );

      // Get public URL
      final String publicUrl = SupabaseService.client.storage
          .from(_storageOcrBucket)
          .getPublicUrl(fileName);

      return publicUrl;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to upload image', e, stackTrace);
      rethrow;
    }
  }

  /// Get OCR job status
  Future<OcrJob> getJobStatus(String jobId) async {
    try {
      final response = await SupabaseService.client
          .from(_ocrJobsTable)
          .select()
          .eq('id', jobId)
          .single();

      return OcrJob.fromJson(response);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get job status', e, stackTrace);
      rethrow;
    }
  }

  /// Wait for OCR job to complete
  /// Returns the OCR result text or throws an error
  Future<String> waitForJobCompletion(
    String jobId, {
    void Function(OcrJob)? onStatusUpdate,
  }) async {
    AppLogger.info('Waiting for OCR job completion: $jobId');

    final Stopwatch stopwatch = Stopwatch()..start();

    while (stopwatch.elapsed < _maxWaitTime) {
      try {
        final OcrJob job = await getJobStatus(jobId);

        // Notify status update
        onStatusUpdate?.call(job);

        if (job.isCompleted) {
          AppLogger.info('OCR job completed successfully');
          stopwatch.stop();
          return job.result ?? '';
        }

        if (job.isFailed) {
          stopwatch.stop();
          throw Exception('OCR job failed: ${job.error ?? "Unknown error"}');
        }

        // Log status
        AppLogger.debug('Job status: ${job.status.name}');

        // Wait before next poll
        await Future<void>.delayed(_pollingInterval);
      } catch (e) {
        if (e.toString().contains('OCR job failed')) {
          rethrow;
        }
        AppLogger.warning('Error polling job status: $e');
        await Future<void>.delayed(_pollingInterval);
      }
    }

    stopwatch.stop();
    throw TimeoutException('OCR job timed out after ${_maxWaitTime.inMinutes} minutes');
  }

  /// Submit and wait for OCR job (convenience method)
  Future<String> processImage(
    String imagePath, {
    void Function(OcrJob)? onStatusUpdate,
  }) async {
    final String jobId = await submitOcrJob(imagePath);
    return await waitForJobCompletion(jobId, onStatusUpdate: onStatusUpdate);
  }

  /// Delete an OCR job
  Future<void> deleteJob(String jobId) async {
    try {
      await SupabaseService.client
          .from(_ocrJobsTable)
          .delete()
          .eq('id', jobId);

      AppLogger.info('OCR job deleted: $jobId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete job', e, stackTrace);
      rethrow;
    }
  }

  /// Get all OCR jobs for the current user
  Future<List<OcrJob>> getAllJobs() async {
    try {
      final response = await SupabaseService.client
          .from(_ocrJobsTable)
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((dynamic json) => OcrJob.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get all jobs', e, stackTrace);
      return <OcrJob>[];
    }
  }
}
