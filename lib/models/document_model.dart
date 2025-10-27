import 'dart:convert';

/// Represents a scanned document with OCR extracted data
class ScannedDocument {
  final String id;
  final String imagePath;
  final DateTime scanDate;
  final String rawText;
  final ParsedDocumentData parsedData;
  final OcrMetadata metadata;

  ScannedDocument({
    required this.id,
    required this.imagePath,
    required this.scanDate,
    required this.rawText,
    required this.parsedData,
    required this.metadata,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'imagePath': imagePath,
        'scanDate': scanDate.toIso8601String(),
        'rawText': rawText,
        'parsedData': parsedData.toJson(),
        'metadata': metadata.toJson(),
      };

  factory ScannedDocument.fromJson(Map<String, dynamic> json) {
    return ScannedDocument(
      id: json['id'] as String,
      imagePath: json['imagePath'] as String,
      scanDate: DateTime.parse(json['scanDate'] as String),
      rawText: json['rawText'] as String,
      parsedData: ParsedDocumentData.fromJson(json['parsedData'] as Map<String, dynamic>),
      metadata: OcrMetadata.fromJson(json['metadata'] as Map<String, dynamic>),
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory ScannedDocument.fromJsonString(String jsonString) {
    return ScannedDocument.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);
  }
}

/// Structured data extracted from the document
class ParsedDocumentData {
  final String? merchantName;
  final DateTime? transactionDate;
  final double? totalAmount;
  final double? taxAmount;
  final double? subtotal;
  final String? currency;
  final String? receiptNumber;
  final String? paymentMethod;
  final List<LineItem> items;
  final Map<String, String> additionalFields;

  ParsedDocumentData({
    this.merchantName,
    this.transactionDate,
    this.totalAmount,
    this.taxAmount,
    this.subtotal,
    this.currency,
    this.receiptNumber,
    this.paymentMethod,
    this.items = const <LineItem>[],
    this.additionalFields = const <String, String>{},
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'merchantName': merchantName,
        'transactionDate': transactionDate?.toIso8601String(),
        'totalAmount': totalAmount,
        'taxAmount': taxAmount,
        'subtotal': subtotal,
        'currency': currency,
        'receiptNumber': receiptNumber,
        'paymentMethod': paymentMethod,
        'items': items.map((LineItem item) => item.toJson()).toList(),
        'additionalFields': additionalFields,
      };

  factory ParsedDocumentData.fromJson(Map<String, dynamic> json) {
    return ParsedDocumentData(
      merchantName: json['merchantName'] as String?,
      transactionDate: json['transactionDate'] != null
          ? DateTime.parse(json['transactionDate'] as String)
          : null,
      totalAmount: json['totalAmount'] != null
          ? (json['totalAmount'] as num).toDouble()
          : null,
      taxAmount: json['taxAmount'] != null
          ? (json['taxAmount'] as num).toDouble()
          : null,
      subtotal: json['subtotal'] != null
          ? (json['subtotal'] as num).toDouble()
          : null,
      currency: json['currency'] as String?,
      receiptNumber: json['receiptNumber'] as String?,
      paymentMethod: json['paymentMethod'] as String?,
      items: (json['items'] as List<dynamic>?)
              ?.map((dynamic item) => LineItem.fromJson(item as Map<String, dynamic>))
              .toList() ??
          <LineItem>[],
      additionalFields: Map<String, String>.from(
          json['additionalFields'] as Map<String, dynamic>? ?? <String, dynamic>{},
      ),
    );
  }
}

/// Represents a line item in the receipt
class LineItem {
  final String description;
  final double? quantity;
  final double? unitPrice;
  final double? totalPrice;

  LineItem({
    required this.description,
    this.quantity,
    this.unitPrice,
    this.totalPrice,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'description': description,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'totalPrice': totalPrice,
      };

  factory LineItem.fromJson(Map<String, dynamic> json) {
    return LineItem(
      description: json['description'] as String,
      quantity: json['quantity'] != null
          ? (json['quantity'] as num).toDouble()
          : null,
      unitPrice: json['unitPrice'] != null
          ? (json['unitPrice'] as num).toDouble()
          : null,
      totalPrice: json['totalPrice'] != null
          ? (json['totalPrice'] as num).toDouble()
          : null,
    );
  }
}

/// Metadata about the OCR process
class OcrMetadata {
  final OcrEngine primaryEngine;
  final OcrEngine? fallbackEngine;
  final double confidence;
  final Duration processingTime;
  final bool usedFallback;
  final String? errorMessage;

  OcrMetadata({
    required this.primaryEngine,
    required this.confidence,
    required this.processingTime,
    required this.usedFallback,
    this.fallbackEngine,
    this.errorMessage,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'primaryEngine': primaryEngine.toString().split('.').last,
        'fallbackEngine': fallbackEngine?.toString().split('.').last,
        'confidence': confidence,
        'processingTimeMs': processingTime.inMilliseconds,
        'usedFallback': usedFallback,
        'errorMessage': errorMessage,
      };

  factory OcrMetadata.fromJson(Map<String, dynamic> json) {
    return OcrMetadata(
      primaryEngine: OcrEngine.values.firstWhere(
        (OcrEngine e) => e.toString().split('.').last == json['primaryEngine'],
      ),
      fallbackEngine: json['fallbackEngine'] != null
          ? OcrEngine.values.firstWhere(
              (OcrEngine e) => e.toString().split('.').last == json['fallbackEngine'],
            )
          : null,
      confidence: (json['confidence'] as num).toDouble(),
      processingTime: Duration(milliseconds: json['processingTimeMs'] as int),
      usedFallback: json['usedFallback'] as bool,
      errorMessage: json['errorMessage'] as String?,
    );
  }
}

/// Available OCR engines
enum OcrEngine {
  googleMLKit,
  tesseract,
  remoteWorker,
}

/// Status of the scanning process
enum ScanStatus {
  idle,
  scanning,
  processing,
  completed,
  error,
}
