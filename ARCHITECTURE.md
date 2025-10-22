# Architecture Documentation

## Overview

Bundok Business follows a **clean architecture** pattern with clear separation of concerns. The module is designed to be modular, testable, and maintainable.

## Architecture Layers

```
┌─────────────────────────────────────────┐
│         Presentation Layer              │
│  (Screens, Widgets, UI Components)     │
├─────────────────────────────────────────┤
│         Business Logic Layer            │
│     (Services, State Management)        │
├─────────────────────────────────────────┤
│            Data Layer                   │
│  (Models, Storage, External APIs)       │
├─────────────────────────────────────────┤
│         Platform Layer                  │
│   (Camera, Permissions, File System)    │
└─────────────────────────────────────────┘
```

## Directory Structure

```
lib/
├── main.dart                           # App entry point, initialization
│
├── models/                             # Data models
│   └── document_model.dart             # ScannedDocument, ParsedDocumentData, etc.
│
├── modules/                            # Feature modules
│   └── scanning/
│       └── document_scanner.dart       # Camera scanning logic
│
├── screens/                            # UI screens
│   └── scan_screen.dart                # Main scanning interface
│
├── services/                           # Business logic services
│   ├── ocr_service.dart                # OCR processing (ML Kit + Tesseract)
│   ├── storage_service.dart            # Secure data persistence
│   ├── localization_service.dart       # i18n management
│   └── supabase_service.dart           # Backend integration (placeholder)
│
├── theme/                              # UI theming
│   └── app_theme.dart                  # Colors, text styles, themes
│
├── utils/                              # Utility functions
│   ├── logger.dart                     # Centralized logging
│   └── text_parser.dart                # Text extraction & parsing
│
└── widgets/                            # Reusable UI components
    ├── scan_button.dart                # Custom scan button
    ├── document_preview.dart           # Image preview widget
    └── parsed_data_card.dart           # Data display widget
```

## Component Responsibilities

### 1. Models (`/models`)

**Purpose**: Define data structures and business entities.

```dart
// ScannedDocument: Main document entity
- id: Unique identifier
- imagePath: File system path
- scanDate: Timestamp
- rawText: Unprocessed OCR text
- parsedData: Structured extracted data
- metadata: OCR processing information

// ParsedDocumentData: Extracted information
- merchantName, transactionDate, totalAmount, etc.
- items: List of line items
- additionalFields: Custom fields

// OcrMetadata: Processing details
- primaryEngine, fallbackEngine
- confidence score
- processing time
```

### 2. Modules (`/modules/scanning`)

**Purpose**: Encapsulate feature-specific logic.

**DocumentScanner**:
- Camera permission handling
- Document capture via `cunning_document_scanner`
- Image storage management
- File system operations

```dart
Future<String?> scanDocument()
Future<bool> _checkCameraPermission()
Future<String> _saveScannedImage(String sourcePath)
```

### 3. Services (`/services`)

**Purpose**: Implement business logic and external integrations.

#### OcrService
```dart
// Primary: Google ML Kit
// Fallback: Tesseract (if confidence < threshold)

processDocument(imagePath) → ScannedDocument
  ├─ _processWithMLKit()
  ├─ _calculateConfidence()
  └─ _processWithTesseract() [fallback]
```

#### StorageService
```dart
// Encrypted local storage using flutter_secure_storage

saveDocument(document) → void
getAllDocuments() → List<ScannedDocument>
getDocument(id) → ScannedDocument?
deleteDocument(id) → void
exportDocuments() → String [JSON]
```

#### LocalizationService
```dart
// Multi-language support

changeLanguage(locale) → void
translate(key) → String
```

#### SupabaseService (Placeholder)
```dart
// Future cloud integration

uploadDocument(document) → void
downloadDocuments() → List<ScannedDocument>
syncDocuments(localDocs) → void
```

### 4. Screens (`/screens`)

**Purpose**: Manage UI state and user interactions.

**ScanScreen** - Main interface:
- State management (idle, scanning, processing, completed, error)
- User flow orchestration
- Progress tracking
- Error handling with UI feedback

```dart
States:
  ScanStatus.idle        → Ready to scan
  ScanStatus.scanning    → Camera active
  ScanStatus.processing  → OCR running
  ScanStatus.completed   → Results displayed
  ScanStatus.error       → Error handling
```

### 5. Utils (`/utils`)

#### Logger
```dart
// Centralized logging utility

AppLogger.debug(message)
AppLogger.info(message)
AppLogger.warning(message)
AppLogger.error(message, error, stackTrace)
```

#### TextParser
```dart
// Intelligent text extraction

parse(rawText) → ParsedDocumentData
  ├─ _extractMerchantName()
  ├─ _extractDate()
  ├─ _extractTotal()
  ├─ _extractTax()
  ├─ _extractCurrency()
  └─ _extractLineItems()
```

### 6. Widgets (`/widgets`)

**Purpose**: Reusable UI components.

- **ScanButton**: Custom circular FAB-style button
- **DocumentPreview**: Image display with error handling
- **ParsedDataCard**: Formatted data presentation

### 7. Theme (`/theme`)

**Purpose**: Centralized UI styling.

```dart
AppTheme.lightTheme  → Light mode configuration
AppTheme.darkTheme   → Dark mode configuration

Colors:
  - primaryColor: #2563EB (Blue)
  - secondaryColor: #10B981 (Green)
  - accentColor: #F59E0B (Amber)
```

## Data Flow

### Document Scanning Flow

```
User Action: Tap "Scan Receipt"
    ↓
[ScanScreen] _handleScanPress()
    ↓
[DocumentScanner] scanDocument()
    ├─ Check camera permission
    ├─ Launch CunningDocumentScanner
    └─ Save image → imagePath
    ↓
[OcrService] processDocument(imagePath)
    ├─ Load image → InputImage
    ├─ [MLKit] processImage() → RecognizedText
    ├─ Calculate confidence
    └─ [If low] [Tesseract] fallback
    ↓
[TextParser] parse(rawText)
    ├─ Extract merchant, date, amounts
    ├─ Parse line items
    └─ Build ParsedDocumentData
    ↓
[OcrService] Build ScannedDocument
    ├─ rawText + parsedData + metadata
    └─ Return ScannedDocument
    ↓
[StorageService] saveDocument(document)
    ├─ Encrypt with flutter_secure_storage
    └─ Persist to device
    ↓
[ScanScreen] Display results
    └─ Show preview + parsed data
```

## State Management

### Current: Provider Pattern

```dart
LocalizationService extends ChangeNotifier
  - Manages app language state
  - Notifies listeners on language change
```

### Future Considerations

For expanded features, consider:
- **Bloc/Cubit**: For complex state logic
- **Riverpod**: For enhanced dependency injection
- **GetX**: For rapid development

## Error Handling Strategy

### Layered Error Handling

```
1. Platform Layer
   ├─ CameraPermissionDeniedException
   ├─ File system errors
   └─ Network errors

2. Service Layer
   ├─ OCR processing errors
   ├─ Storage errors
   └─ Parsing errors

3. Presentation Layer
   ├─ User-friendly error messages
   ├─ Error dialogs
   └─ Snackbar notifications
```

### Error Recovery

```dart
try {
  // Operation
} on SpecificException catch (e) {
  // Handle specific error
  AppLogger.error('Specific error', e);
  // Show user-friendly message
} catch (e, stackTrace) {
  // Handle general error
  AppLogger.error('Unexpected error', e, stackTrace);
  // Provide fallback or retry option
}
```

## Security Architecture

### Data Protection

```
1. Storage Encryption
   └─ flutter_secure_storage
      ├─ Android: EncryptedSharedPreferences
      └─ iOS: Keychain Services

2. Data Isolation
   └─ App-specific directories
      ├─ Documents: /data/user/0/{app}/files
      └─ Scans: /documents/scans

3. No Cloud Storage (by default)
   └─ All data local until explicitly synced
```

### Permission Model

```
Runtime Permissions:
  ├─ Camera (required)
  ├─ Storage (required for Android < 13)
  └─ Photo Library (iOS)

Permission Flow:
  Request → Grant → Use → Re-check (if denied)
```

## Performance Considerations

### OCR Performance

```
Average Processing Time:
  ├─ Image capture: 1-2 seconds
  ├─ ML Kit OCR: 1-3 seconds
  ├─ Parsing: < 100ms
  └─ Storage: < 50ms

Total: 2-5 seconds per document
```

### Optimization Strategies

1. **Image Compression**: Resize images before OCR
2. **Async Processing**: Non-blocking UI during OCR
3. **Caching**: Cache OCR results
4. **Lazy Loading**: Load history on demand
5. **Batch Operations**: Process multiple documents efficiently

## Testing Strategy

### Unit Tests
- Models: Serialization/deserialization
- Utils: Text parsing logic
- Services: OCR processing, storage operations

### Widget Tests
- UI components rendering
- User interactions
- State changes

### Integration Tests
- End-to-end scanning flow
- Permission handling
- Storage operations

### Manual Testing
- Various receipt formats
- Different lighting conditions
- Multiple languages
- Edge cases (damaged receipts, etc.)

## Extensibility

### Adding New Features

1. **New Data Fields**:
   - Update `ParsedDocumentData` model
   - Add parsing logic in `TextParser`
   - Update UI in `ParsedDataCard`

2. **New OCR Engine**:
   - Add engine to `OcrEngine` enum
   - Implement in `OcrService`
   - Update fallback logic

3. **New Language**:
   - Add `{lang}.json` in `/assets/lang`
   - Update `supportedLocales` in `main.dart`
   - Test RTL layout (if applicable)

4. **Backend Integration**:
   - Complete `SupabaseService` implementation
   - Add sync logic
   - Implement conflict resolution

## Dependencies Graph

```
main.dart
  ├─ screens/scan_screen.dart
  │   ├─ modules/scanning/document_scanner.dart
  │   ├─ services/ocr_service.dart
  │   │   ├─ models/document_model.dart
  │   │   └─ utils/text_parser.dart
  │   ├─ services/storage_service.dart
  │   │   └─ models/document_model.dart
  │   └─ widgets/*
  ├─ theme/app_theme.dart
  └─ services/localization_service.dart
```

## Future Architecture Improvements

1. **Dependency Injection**: Use GetIt or Riverpod
2. **Repository Pattern**: Abstract data sources
3. **Use Cases**: Separate business logic from services
4. **Feature Modules**: Modularize by feature (scanning, history, reports)
5. **Clean Architecture**: Implement full Uncle Bob architecture
6. **Reactive Streams**: Use Streams for real-time updates

## Design Patterns Used

- **Singleton**: Services (OcrService, StorageService)
- **Factory**: Model deserialization
- **Observer**: Provider for state management
- **Strategy**: OCR engine selection (ML Kit vs Tesseract)
- **Builder**: Document construction in OcrService
- **Facade**: StorageService abstracts secure storage complexity

## Coding Standards

- **Null Safety**: Full null-safety compliance
- **Immutability**: Prefer `final` and `const`
- **Type Safety**: Explicit types everywhere
- **Comments**: Comprehensive documentation
- **Naming**: Clear, descriptive names
- **Error Handling**: Never silent failures
- **Logging**: Log all important operations

---

**Last Updated**: October 22, 2024  
**Architecture Version**: 1.0  
**Flutter Version**: >=3.0.0
