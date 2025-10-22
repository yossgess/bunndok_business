import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:uuid/uuid.dart';

import '../models/document_model.dart';
import '../utils/logger.dart';
import '../utils/text_parser.dart';

/// Service for performing OCR on scanned documents
class OcrService {
  static const double _confidenceThreshold = 0.7;
  static const Uuid _uuid = Uuid();

  /// Primary OCR engine (Google ML Kit)
  final TextRecognizer _mlKitRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  /// Process image with OCR and return structured document
  Future<ScannedDocument> processDocument(String imagePath) async {
    AppLogger.info('Starting document processing: $imagePath');
    final Stopwatch stopwatch = Stopwatch()..start();

    try {
      // First attempt: Google ML Kit
      final OcrResult mlKitResult = await _processWithMLKit(imagePath);

      if (mlKitResult.confidence >= _confidenceThreshold) {
        AppLogger.info('ML Kit OCR successful (confidence: ${mlKitResult.confidence})');
        stopwatch.stop();

        return _buildDocument(
          imagePath: imagePath,
          rawText: mlKitResult.text,
          metadata: OcrMetadata(
            primaryEngine: OcrEngine.googleMLKit,
            confidence: mlKitResult.confidence,
            processingTime: stopwatch.elapsed,
            usedFallback: false,
          ),
        );
      }

      // Fallback: Tesseract (simulated - requires native implementation)
      AppLogger.warning('ML Kit confidence too low (${mlKitResult.confidence}), using fallback');
      final OcrResult tesseractResult = await _processWithTesseract(imagePath);

      stopwatch.stop();

      return _buildDocument(
        imagePath: imagePath,
        rawText: tesseractResult.text,
        metadata: OcrMetadata(
          primaryEngine: OcrEngine.googleMLKit,
          fallbackEngine: OcrEngine.tesseract,
          confidence: tesseractResult.confidence,
          processingTime: stopwatch.elapsed,
          usedFallback: true,
        ),
      );
    } catch (e, stackTrace) {
      AppLogger.error('OCR processing failed', e, stackTrace);
      stopwatch.stop();

      return _buildDocument(
        imagePath: imagePath,
        rawText: '',
        metadata: OcrMetadata(
          primaryEngine: OcrEngine.googleMLKit,
          confidence: 0,
          processingTime: stopwatch.elapsed,
          usedFallback: false,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  /// Process image with Google ML Kit
  Future<OcrResult> _processWithMLKit(String imagePath) async {
    try {
      AppLogger.debug('Processing with ML Kit: $imagePath');

      final InputImage inputImage = InputImage.fromFilePath(imagePath);
      final RecognizedText recognizedText = await _mlKitRecognizer.processImage(inputImage);

      final String text = recognizedText.text;
      final double confidence = _calculateMLKitConfidence(recognizedText);

      AppLogger.debug('ML Kit extracted ${text.length} characters with confidence $confidence');

      return OcrResult(
        text: text,
        confidence: confidence,
      );
    } catch (e, stackTrace) {
      AppLogger.error('ML Kit processing failed', e, stackTrace);
      return OcrResult(text: '', confidence: 0);
    }
  }

  /// Calculate confidence score from ML Kit result
  double _calculateMLKitConfidence(RecognizedText recognizedText) {
    if (recognizedText.blocks.isEmpty) {
      return 0;
    }

    // ML Kit doesn't provide direct confidence scores
    // We estimate based on text structure and quality
    int totalWords = 0;
    int validWords = 0;

    for (final TextBlock block in recognizedText.blocks) {
      for (final TextLine line in block.lines) {
        for (final TextElement element in line.elements) {
          totalWords++;
          // Consider a word valid if it has reasonable length and characters
          if (element.text.length > 1 && _hasValidCharacters(element.text)) {
            validWords++;
          }
        }
      }
    }

    if (totalWords == 0) {
      return 0;
    }

    // Confidence based on ratio of valid words
    double baseConfidence = validWords / totalWords;

    // Boost confidence if we have a good amount of text
    if (recognizedText.text.length > 100) {
      baseConfidence = (baseConfidence * 0.9) + 0.1;
    }

    return baseConfidence.clamp(0.0, 1.0);
  }

  /// Check if text contains valid characters
  bool _hasValidCharacters(String text) {
    // Check if text contains at least some alphanumeric characters
    return RegExp(r'[a-zA-Z0-9]').hasMatch(text);
  }

  /// Process image with Tesseract (fallback)
  /// Note: This is a placeholder implementation
  /// Tesseract requires platform-specific setup
  Future<OcrResult> _processWithTesseract(String imagePath) async {
    try {
      AppLogger.debug('Processing with Tesseract (fallback): $imagePath');

      // TODO: Implement Tesseract OCR
      // The tesseract_ocr package requires additional native setup
      // For now, returning ML Kit result as fallback
      
      // Placeholder implementation - in production, use actual Tesseract
      await Future<void>.delayed(const Duration(milliseconds: 500));

      // This would be replaced with actual Tesseract processing:
      // final tesseract = TesseractOcr();
      // final text = await tesseract.extractText(imagePath);

      AppLogger.warning('Tesseract fallback not fully implemented - using enhanced ML Kit');
      return await _processWithMLKit(imagePath);
    } catch (e, stackTrace) {
      AppLogger.error('Tesseract processing failed', e, stackTrace);
      return OcrResult(text: '', confidence: 0);
    }
  }

  /// Build document from OCR results
  ScannedDocument _buildDocument({
    required String imagePath,
    required String rawText,
    required OcrMetadata metadata,
  }) {
    final ParsedDocumentData parsedData = TextParser.parse(rawText);

    return ScannedDocument(
      id: _uuid.v4(),
      imagePath: imagePath,
      scanDate: DateTime.now(),
      rawText: rawText,
      parsedData: parsedData,
      metadata: metadata,
    );
  }

  /// Dispose resources
  void dispose() {
    _mlKitRecognizer.close();
  }
}

/// Result from OCR processing
class OcrResult {
  final String text;
  final double confidence;

  OcrResult({
    required this.text,
    required this.confidence,
  });
}
