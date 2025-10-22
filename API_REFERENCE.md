# API Reference

Quick reference guide for the Bundok Business Document Scanning Module.

## Core Services

### OcrService

OCR processing service with ML Kit primary and Tesseract fallback.

```dart
import 'package:bundok_business/services/ocr_service.dart';

final ocrService = OcrService();

// Process a document
Future<ScannedDocument> document = await ocrService.processDocument(imagePath);

// Clean up
ocrService.dispose();
```

**Methods**:

| Method | Parameters | Returns | Description |
|--------|-----------|---------|-------------|
| `processDocument()` | `String imagePath` | `Future<ScannedDocument>` | Process image with OCR |
| `dispose()` | - | `void` | Release resources |

---

### StorageService

Secure local storage for scanned documents.

```dart
import 'package:bundok_business/services/storage_service.dart';

final storageService = StorageService();

// Save document
await storageService.saveDocument(document);

// Get all documents
List<ScannedDocument> documents = await storageService.getAllDocuments();

// Get specific document
ScannedDocument? doc = await storageService.getDocument(documentId);

// Delete document
await storageService.deleteDocument(documentId);

// Clear all
await storageService.clearAllDocuments();

// Export as JSON
String json = await storageService.exportDocuments();

// Import from JSON
await storageService.importDocuments(jsonString);
```

**Methods**:

| Method | Parameters | Returns | Description |
|--------|-----------|---------|-------------|
| `saveDocument()` | `ScannedDocument` | `Future<void>` | Save document securely |
| `getAllDocuments()` | - | `Future<List<ScannedDocument>>` | Get all documents |
| `getDocument()` | `String id` | `Future<ScannedDocument?>` | Get by ID |
| `deleteDocument()` | `String id` | `Future<void>` | Delete document |
| `clearAllDocuments()` | - | `Future<void>` | Clear all data |
| `getDocumentCount()` | - | `Future<int>` | Get count |
| `exportDocuments()` | - | `Future<String>` | Export as JSON |
| `importDocuments()` | `String json` | `Future<void>` | Import from JSON |

---

### DocumentScanner

Camera-based document scanning.

```dart
import 'package:bundok_business/modules/scanning/document_scanner.dart';

final scanner = DocumentScanner();

// Scan document
String? imagePath = await scanner.scanDocument();

if (imagePath != null) {
  // Image captured successfully
}

// Get all scanned images
List<String> images = await scanner.getAllScannedImages();

// Delete scanned image
await scanner.deleteScannedImage(imagePath);

// Clear all scanned images
await scanner.clearAllScannedImages();
```

**Methods**:

| Method | Parameters | Returns | Description |
|--------|-----------|---------|-------------|
| `scanDocument()` | - | `Future<String?>` | Launch camera & scan |
| `getAllScannedImages()` | - | `Future<List<String>>` | Get all image paths |
| `deleteScannedImage()` | `String path` | `Future<void>` | Delete image |
| `clearAllScannedImages()` | - | `Future<void>` | Clear all images |

**Exceptions**:
- `CameraPermissionDeniedException`: Camera permission denied

---

### LocalizationService

Multi-language support.

```dart
import 'package:bundok_business/services/localization_service.dart';

final localization = LocalizationService();

// Change language
await localization.changeLanguage(Locale('fr', 'FR'));

// Get translated string
String text = localization.translate('scan_receipt');
// Or shorthand
String text = localization.t('scan_receipt');

// Get current locale
Locale current = localization.currentLocale;
```

**Supported Locales**:
- `Locale('en', 'US')` - English
- `Locale('fr', 'FR')` - French
- `Locale('ar', 'SA')` - Arabic

---

## Data Models

### ScannedDocument

Main document entity.

```dart
class ScannedDocument {
  final String id;                      // Unique identifier (UUID)
  final String imagePath;               // File system path
  final DateTime scanDate;              // Scan timestamp
  final String rawText;                 // Raw OCR output
  final ParsedDocumentData parsedData;  // Structured data
  final OcrMetadata metadata;           // OCR metadata
  
  // Serialization
  Map<String, dynamic> toJson();
  factory ScannedDocument.fromJson(Map<String, dynamic> json);
  String toJsonString();
  factory ScannedDocument.fromJsonString(String jsonString);
}
```

---

### ParsedDocumentData

Extracted structured data.

```dart
class ParsedDocumentData {
  final String? merchantName;           // Merchant/store name
  final DateTime? transactionDate;      // Transaction date
  final double? totalAmount;            // Total amount
  final double? taxAmount;              // Tax amount
  final double? subtotal;               // Subtotal
  final String? currency;               // Currency code (USD, EUR, etc.)
  final String? receiptNumber;          // Receipt/invoice number
  final String? paymentMethod;          // Payment method
  final List<LineItem> items;           // Line items
  final Map<String, String> additionalFields; // Custom fields
  
  // Serialization
  Map<String, dynamic> toJson();
  factory ParsedDocumentData.fromJson(Map<String, dynamic> json);
}
```

---

### LineItem

Individual line item on receipt.

```dart
class LineItem {
  final String description;    // Item description
  final double? quantity;       // Quantity
  final double? unitPrice;      // Unit price
  final double? totalPrice;     // Total price
  
  // Serialization
  Map<String, dynamic> toJson();
  factory LineItem.fromJson(Map<String, dynamic> json);
}
```

---

### OcrMetadata

OCR processing metadata.

```dart
class OcrMetadata {
  final OcrEngine primaryEngine;      // Primary OCR engine used
  final OcrEngine? fallbackEngine;    // Fallback engine (if used)
  final double confidence;            // Confidence score (0.0-1.0)
  final Duration processingTime;      // Processing duration
  final bool usedFallback;            // Whether fallback was used
  final String? errorMessage;         // Error message (if any)
  
  // Serialization
  Map<String, dynamic> toJson();
  factory OcrMetadata.fromJson(Map<String, dynamic> json);
}
```

---

### Enums

```dart
enum OcrEngine {
  googleMLKit,
  tesseract,
}

enum ScanStatus {
  idle,
  scanning,
  processing,
  completed,
  error,
}
```

---

## Utilities

### AppLogger

Centralized logging.

```dart
import 'package:bundok_business/utils/logger.dart';

// Initialize (optional)
AppLogger.init(minLevel: LogLevel.debug);

// Log messages
AppLogger.debug('Debug message');
AppLogger.info('Info message');
AppLogger.warning('Warning message');
AppLogger.error('Error message', error, stackTrace);
```

**Log Levels**:
- `LogLevel.debug` - Development logging
- `LogLevel.info` - Informational messages
- `LogLevel.warning` - Warnings
- `LogLevel.error` - Errors with stack traces

---

### TextParser

Text parsing and extraction.

```dart
import 'package:bundok_business/utils/text_parser.dart';

String rawText = "...OCR output...";

// Parse into structured data
ParsedDocumentData parsedData = TextParser.parse(rawText);

print(parsedData.merchantName);  // Extracted merchant
print(parsedData.totalAmount);   // Extracted total
print(parsedData.transactionDate); // Extracted date
```

**Extraction Methods** (internal):
- `_extractMerchantName()`
- `_extractDate()`
- `_extractTotal()`
- `_extractTax()`
- `_extractSubtotal()`
- `_extractCurrency()`
- `_extractReceiptNumber()`
- `_extractPaymentMethod()`
- `_extractLineItems()`

---

## Widgets

### ScanButton

Custom circular scan button.

```dart
import 'package:bundok_business/widgets/scan_button.dart';

ScanButton(
  onPressed: () {
    // Handle scan action
  },
)
```

**Properties**:
- `onPressed`: `VoidCallback` - Callback when pressed

---

### DocumentPreview

Image preview widget.

```dart
import 'package:bundok_business/widgets/document_preview.dart';

DocumentPreview(
  imagePath: '/path/to/image.jpg',
)
```

**Properties**:
- `imagePath`: `String` - Path to image file

---

### ParsedDataCard

Display parsed data.

```dart
import 'package:bundok_business/widgets/parsed_data_card.dart';

ParsedDataCard(
  parsedData: parsedDocumentData,
)
```

**Properties**:
- `parsedData`: `ParsedDocumentData` - Data to display

---

## Complete Example

### Full Scanning Workflow

```dart
import 'package:bundok_business/modules/scanning/document_scanner.dart';
import 'package:bundok_business/services/ocr_service.dart';
import 'package:bundok_business/services/storage_service.dart';
import 'package:bundok_business/models/document_model.dart';

Future<void> scanAndProcessDocument() async {
  // 1. Initialize services
  final scanner = DocumentScanner();
  final ocrService = OcrService();
  final storageService = StorageService();
  
  try {
    // 2. Scan document
    final imagePath = await scanner.scanDocument();
    
    if (imagePath == null) {
      print('Scan cancelled');
      return;
    }
    
    // 3. Process with OCR
    final document = await ocrService.processDocument(imagePath);
    
    // 4. Save to secure storage
    await storageService.saveDocument(document);
    
    // 5. Access parsed data
    print('Merchant: ${document.parsedData.merchantName}');
    print('Total: ${document.parsedData.totalAmount}');
    print('Date: ${document.parsedData.transactionDate}');
    print('Confidence: ${document.metadata.confidence}');
    
    // 6. Get all documents
    final allDocuments = await storageService.getAllDocuments();
    print('Total scanned: ${allDocuments.length}');
    
  } on CameraPermissionDeniedException catch (e) {
    print('Permission denied: $e');
  } catch (e, stackTrace) {
    print('Error: $e');
    AppLogger.error('Scan failed', e, stackTrace);
  } finally {
    // 7. Clean up
    ocrService.dispose();
  }
}
```

---

## Error Handling

### Common Exceptions

```dart
try {
  await scanner.scanDocument();
} on CameraPermissionDeniedException catch (e) {
  // Handle permission denied
  showDialog(/* Permission required dialog */);
} catch (e) {
  // Handle general errors
  showSnackBar('Scan failed: $e');
}
```

---

## Constants & Configuration

### OCR Configuration

Located in `lib/services/ocr_service.dart`:

```dart
// Confidence threshold for fallback
static const double _confidenceThreshold = 0.7;

// Adjust this value between 0.0 and 1.0
// Higher = stricter (uses fallback more often)
// Lower = more lenient (uses primary more often)
```

### Theme Configuration

Located in `lib/theme/app_theme.dart`:

```dart
// Primary colors
static const Color primaryColor = Color(0xFF2563EB);
static const Color secondaryColor = Color(0xFF10B981);
static const Color accentColor = Color(0xFFF59E0B);
```

---

## State Management

### Using Provider

```dart
// Access localization service
final localization = Provider.of<LocalizationService>(context);
localization.changeLanguage(Locale('fr', 'FR'));

// Or with Consumer
Consumer<LocalizationService>(
  builder: (context, localization, child) {
    return Text(localization.t('scan_receipt'));
  },
)
```

---

## Testing

### Unit Test Example

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:bundok_business/utils/text_parser.dart';

void main() {
  test('Parse total amount from text', () {
    final rawText = 'TOTAL: \$45.99';
    final parsedData = TextParser.parse(rawText);
    
    expect(parsedData.totalAmount, 45.99);
  });
}
```

---

## Performance Tips

1. **Dispose services**: Always call `dispose()` on OcrService
2. **Compress images**: Large images slow down OCR
3. **Batch operations**: Process multiple documents efficiently
4. **Cache results**: Don't re-process same images
5. **Background processing**: Use isolates for heavy operations

---

## Security Best Practices

1. **Never log sensitive data**: Avoid logging amounts, merchant names
2. **Secure storage only**: Always use `StorageService` for persistence
3. **Validate input**: Sanitize all parsed data before display
4. **Clean up files**: Delete temporary images after processing
5. **Permissions**: Request only when needed, explain why

---

## Migration Guide

### From Local to Cloud Storage

```dart
// 1. Export local data
final json = await storageService.exportDocuments();

// 2. Initialize Supabase
await SupabaseService.initialize(
  url: 'YOUR_URL',
  anonKey: 'YOUR_KEY',
);

// 3. Upload documents
final documents = await storageService.getAllDocuments();
for (final doc in documents) {
  await SupabaseService.uploadDocument(doc);
}
```

---

## Version Compatibility

| Package | Version | Min SDK |
|---------|---------|---------|
| Flutter | >=3.0.0 | - |
| Dart | >=3.0.0 | - |
| Android | - | API 21+ |
| iOS | - | 11.0+ |

---

**Last Updated**: October 22, 2024  
**API Version**: 1.0.0  
**Flutter Version**: >=3.0.0
