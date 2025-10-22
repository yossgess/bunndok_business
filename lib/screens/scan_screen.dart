import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/document_model.dart';
import '../modules/scanning/document_scanner.dart';
import '../services/ocr_service.dart';
import '../services/storage_service.dart';
import '../utils/logger.dart';
import '../widgets/document_preview.dart';
import '../widgets/parsed_data_card.dart';
import '../widgets/scan_button.dart';

/// Main screen for document scanning and OCR
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final DocumentScanner _scanner = DocumentScanner();
  final OcrService _ocrService = OcrService();
  final StorageService _storageService = StorageService();

  ScanStatus _status = ScanStatus.idle;
  ScannedDocument? _currentDocument;
  String? _errorMessage;
  double _progress = 0;

  @override
  void dispose() {
    _ocrService.dispose();
    super.dispose();
  }

  /// Handle scan button press
  Future<void> _handleScanPress() async {
    setState(() {
      _status = ScanStatus.scanning;
      _errorMessage = null;
      _currentDocument = null;
      _progress = 0;
    });

    try {
      // Step 1: Scan document (30% progress)
      AppLogger.info('Starting document scan...');
      final String? imagePath = await _scanner.scanDocument();

      if (imagePath == null) {
        // User cancelled
        setState(() {
          _status = ScanStatus.idle;
        });
        return;
      }

      setState(() {
        _progress = 0.3;
        _status = ScanStatus.processing;
      });

      // Step 2: Process with OCR (70% progress)
      AppLogger.info('Processing with OCR...');
      final ScannedDocument document = await _ocrService.processDocument(imagePath);

      setState(() {
        _progress = 1.0;
      });

      // Step 3: Save to secure storage
      AppLogger.info('Saving to secure storage...');
      await _storageService.saveDocument(document);

      setState(() {
        _currentDocument = document;
        _status = ScanStatus.completed;
      });

      _showSuccessSnackBar();
    } on CameraPermissionDeniedException catch (e) {
      AppLogger.warning('Camera permission denied');
      setState(() {
        _status = ScanStatus.error;
        _errorMessage = e.toString();
      });
      _showErrorDialog('Permission Required', e.toString());
    } catch (e, stackTrace) {
      AppLogger.error('Scan failed', e, stackTrace);
      setState(() {
        _status = ScanStatus.error;
        _errorMessage = e.toString();
      });
      _showErrorDialog('Scan Failed', 'An error occurred while scanning the document. Please try again.');
    }
  }

  /// Show success snackbar
  void _showSuccessSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: <Widget>[
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Text('Document scanned and saved successfully!'),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 3),
      ),
    );
  }

  /// Show error dialog
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Clear current scan
  void _clearScan() {
    setState(() {
      _currentDocument = null;
      _status = ScanStatus.idle;
      _errorMessage = null;
      _progress = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Receipt'),
        actions: <Widget>[
          if (_currentDocument != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _clearScan,
              tooltip: 'New Scan',
            ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: _showHistory,
            tooltip: 'Scan History',
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_status == ScanStatus.idle) {
      return _buildIdleState();
    } else if (_status == ScanStatus.scanning || _status == ScanStatus.processing) {
      return _buildProcessingState();
    } else if (_status == ScanStatus.completed && _currentDocument != null) {
      return _buildCompletedState();
    } else {
      return _buildErrorState();
    }
  }

  /// Idle state - ready to scan
  Widget _buildIdleState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.document_scanner,
            size: 120,
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 32),
          Text(
            'Ready to Scan',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              'Tap the button below to scan a receipt or invoice',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 48),
          ScanButton(onPressed: _handleScanPress),
        ],
      ),
    );
  }

  /// Processing state - scanning or running OCR
  Widget _buildProcessingState() {
    final String statusText = _status == ScanStatus.scanning
        ? 'Scanning document...'
        : 'Processing with OCR...';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const CircularProgressIndicator(strokeWidth: 3),
            const SizedBox(height: 32),
            Text(
              statusText,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: _progress,
              backgroundColor: Colors.grey[300],
            ),
            const SizedBox(height: 8),
            Text(
              '${(_progress * 100).toInt()}%',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  /// Completed state - show results
  Widget _buildCompletedState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Document preview
          DocumentPreview(imagePath: _currentDocument!.imagePath),
          const SizedBox(height: 16),

          // OCR Metadata
          _buildMetadataCard(),
          const SizedBox(height: 16),

          // Parsed data
          ParsedDataCard(parsedData: _currentDocument!.parsedData),
          const SizedBox(height: 16),

          // Action buttons
          Row(
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _clearScan,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Scan Another'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build metadata card
  Widget _buildMetadataCard() {
    final OcrMetadata metadata = _currentDocument!.metadata;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'OCR Information',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const Divider(height: 24),
            _buildMetadataRow('Engine', metadata.primaryEngine.name),
            if (metadata.usedFallback)
              _buildMetadataRow('Fallback', metadata.fallbackEngine?.name ?? 'N/A'),
            _buildMetadataRow('Confidence', '${(metadata.confidence * 100).toStringAsFixed(1)}%'),
            _buildMetadataRow('Processing Time', '${metadata.processingTime.inMilliseconds}ms'),
            if (metadata.errorMessage != null)
              _buildMetadataRow('Error', metadata.errorMessage!, isError: true),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataRow(String label, String value, {bool isError = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: isError ? Theme.of(context).colorScheme.error : null,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// Error state
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.error_outline,
              size: 80,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 24),
            Text(
              'Scan Failed',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'An unexpected error occurred',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _clearScan,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  /// Show scan history
  Future<void> _showHistory() async {
    final List<ScannedDocument> documents = await _storageService.getAllDocuments();

    if (!mounted) {
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (BuildContext context, ScrollController scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: <Widget>[
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'Scan History',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        '${documents.length} scans',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 24),
                Expanded(
                  child: documents.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Icon(
                                Icons.inbox_outlined,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No scans yet',
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: documents.length,
                          itemBuilder: (BuildContext context, int index) {
                            final ScannedDocument doc = documents[documents.length - 1 - index];
                            return _buildHistoryItem(doc);
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistoryItem(ScannedDocument document) {
    final DateFormat dateFormat = DateFormat('MMM d, yyyy HH:mm');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            File(document.imagePath),
            width: 60,
            height: 60,
            fit: BoxFit.cover,
            errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) {
              return Container(
                width: 60,
                height: 60,
                color: Colors.grey[300],
                child: const Icon(Icons.image_not_supported),
              );
            },
          ),
        ),
        title: Text(
          document.parsedData.merchantName ?? 'Unknown Merchant',
          style: Theme.of(context).textTheme.titleMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (document.parsedData.totalAmount != null)
              Text(
                '${document.parsedData.currency ?? ''} ${document.parsedData.totalAmount!.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            Text(
              dateFormat.format(document.scanDate),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            await _storageService.deleteDocument(document.id);
            if (mounted) {
              if (context.mounted) {
                Navigator.of(context).pop();
              }
              _showHistory();
            }
          },
        ),
        onTap: () {
          Navigator.of(context).pop();
          setState(() {
            _currentDocument = document;
            _status = ScanStatus.completed;
          });
        },
      ),
    );
  }
}
