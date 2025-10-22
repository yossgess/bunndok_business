import 'package:intl/intl.dart';
import '../models/document_model.dart';
import 'logger.dart';

/// Utility class for parsing structured data from OCR text
class TextParser {
  /// Parse OCR text into structured document data
  static ParsedDocumentData parse(String rawText) {
    AppLogger.info('Starting text parsing...');

    try {
      final List<String> lines = rawText.split('\n').map((String l) => l.trim()).where((String l) => l.isNotEmpty).toList();

      return ParsedDocumentData(
        merchantName: _extractMerchantName(lines),
        transactionDate: _extractDate(rawText),
        totalAmount: _extractTotal(rawText),
        taxAmount: _extractTax(rawText),
        subtotal: _extractSubtotal(rawText),
        currency: _extractCurrency(rawText),
        receiptNumber: _extractReceiptNumber(rawText),
        paymentMethod: _extractPaymentMethod(rawText),
        items: _extractLineItems(lines),
      );
    } catch (e, stackTrace) {
      AppLogger.error('Error parsing text', e, stackTrace);
      return ParsedDocumentData();
    }
  }

  /// Extract merchant name (usually at the top of the receipt)
  static String? _extractMerchantName(List<String> lines) {
    if (lines.isEmpty) {
      return null;
    }

    // Merchant name is typically in the first few lines
    // Look for lines with letters and possibly numbers, excluding common words
    for (int i = 0; i < lines.length && i < 5; i++) {
      final String line = lines[i];
      if (line.length > 3 &&
          line.length < 50 &&
          !_isCommonHeaderWord(line) &&
          !_containsPrice(line) &&
          !_containsDate(line)) {
        return line;
      }
    }

    return lines.isNotEmpty ? lines[0] : null;
  }

  /// Extract transaction date
  static DateTime? _extractDate(String text) {
    // Common date patterns
    final List<RegExp> patterns = <RegExp>[
      RegExp(r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})\b'),
      RegExp(r'\b(\d{4})[/-](\d{1,2})[/-](\d{1,2})\b'),
      RegExp(r'\b(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s+(\d{2,4})\b', caseSensitive: false),
    ];

    for (final RegExp pattern in patterns) {
      final RegExpMatch? match = pattern.firstMatch(text);
      if (match != null) {
        try {
          final String matched = match.group(0)!;
          return _parseDate(matched);
        } catch (e) {
          AppLogger.debug('Failed to parse date: ${match.group(0)}', e);
        }
      }
    }

    return null;
  }

  /// Parse date string into DateTime
  static DateTime? _parseDate(String dateStr) {
    final List<String> formats = <String>[
      'dd/MM/yyyy',
      'MM/dd/yyyy',
      'yyyy-MM-dd',
      'dd-MM-yyyy',
      'd MMM yyyy',
      'MMM d, yyyy',
    ];

    for (final String format in formats) {
      try {
        return DateFormat(format).parse(dateStr);
      } catch (e) {
        // Try next format
      }
    }

    return null;
  }

  /// Extract total amount
  static double? _extractTotal(String text) {
    final List<RegExp> patterns = <RegExp>[
      RegExp(r'(?:total|sum|montant|إجمالي)[:\s]*\$?€?([0-9,]+\.?\d{0,2})', caseSensitive: false),
      RegExp(r'\btotal[:\s]*\$?€?([0-9,]+\.?\d{0,2})', caseSensitive: false),
      RegExp(r'(?:grand\s+total|final\s+total)[:\s]*\$?€?([0-9,]+\.?\d{0,2})', caseSensitive: false),
    ];

    return _extractAmount(text, patterns);
  }

  /// Extract tax amount
  static double? _extractTax(String text) {
    final List<RegExp> patterns = <RegExp>[
      RegExp(r'(?:tax|vat|tva|ضريبة)[:\s]*\$?€?([0-9,]+\.?\d{0,2})', caseSensitive: false),
      RegExp(r'(?:sales\s+tax|tax\s+amount)[:\s]*\$?€?([0-9,]+\.?\d{0,2})', caseSensitive: false),
    ];

    return _extractAmount(text, patterns);
  }

  /// Extract subtotal amount
  static double? _extractSubtotal(String text) {
    final List<RegExp> patterns = <RegExp>[
      RegExp(r'(?:subtotal|sub-total|sous-total)[:\s]*\$?€?([0-9,]+\.?\d{0,2})', caseSensitive: false),
    ];

    return _extractAmount(text, patterns);
  }

  /// Extract amount from text using patterns
  static double? _extractAmount(String text, List<RegExp> patterns) {
    for (final RegExp pattern in patterns) {
      final RegExpMatch? match = pattern.firstMatch(text);
      if (match != null && match.groupCount >= 1) {
        final String amountStr = match.group(1)!.replaceAll(',', '');
        try {
          return double.parse(amountStr);
        } catch (e) {
          AppLogger.debug('Failed to parse amount: $amountStr', e);
        }
      }
    }

    return null;
  }

  /// Extract currency
  static String? _extractCurrency(String text) {
    final Map<String, String> currencySymbols = <String, String>{
      r'\$': 'USD',
      r'€': 'EUR',
      r'£': 'GBP',
      r'¥': 'JPY',
      r'₹': 'INR',
      r'د\.إ': 'AED',
      r'ر\.س': 'SAR',
    };

    for (final MapEntry<String, String> entry in currencySymbols.entries) {
      if (RegExp(entry.key).hasMatch(text)) {
        return entry.value;
      }
    }

    // Look for currency codes
    final RegExp currencyCodePattern = RegExp(r'\b(USD|EUR|GBP|JPY|INR|AED|SAR|MAD|TND|DZD)\b');
    final RegExpMatch? match = currencyCodePattern.firstMatch(text);
    if (match != null) {
      return match.group(1);
    }

    return null;
  }

  /// Extract receipt/invoice number
  static String? _extractReceiptNumber(String text) {
    final List<RegExp> patterns = <RegExp>[
      RegExp(r'(?:receipt|invoice|bill|ticket|facture)[\s#:]*([A-Z0-9-]+)', caseSensitive: false),
      RegExp(r'(?:no|number|#|num|n°)[\s:]*([A-Z0-9-]{3,})', caseSensitive: false),
    ];

    for (final RegExp pattern in patterns) {
      final RegExpMatch? match = pattern.firstMatch(text);
      if (match != null && match.groupCount >= 1) {
        return match.group(1);
      }
    }

    return null;
  }

  /// Extract payment method
  static String? _extractPaymentMethod(String text) {
    final List<String> methods = <String>['cash', 'card', 'credit', 'debit', 'visa', 'mastercard', 'amex', 'paypal', 'espèces', 'carte'];

    for (final String method in methods) {
      if (text.toLowerCase().contains(method)) {
        return method.toUpperCase();
      }
    }

    return null;
  }

  /// Extract line items (simplified)
  static List<LineItem> _extractLineItems(List<String> lines) {
    final List<LineItem> items = <LineItem>[];

    // Look for lines that contain both text and a price
    final RegExp itemPattern = RegExp(r'^(.+?)\s+\$?€?([0-9,]+\.?\d{0,2})$');

    for (final String line in lines) {
      final RegExpMatch? match = itemPattern.firstMatch(line);
      if (match != null && match.groupCount >= 2) {
        final String description = match.group(1)!.trim();
        final String priceStr = match.group(2)!.replaceAll(',', '');

        try {
          final double price = double.parse(priceStr);
          
          // Filter out total/subtotal lines
          if (!_isTotalLine(description)) {
            items.add(LineItem(
              description: description,
              totalPrice: price,
            ),);
          }
        } catch (e) {
          // Skip invalid prices
        }
      }
    }

    return items;
  }

  /// Check if line is a total/subtotal line
  static bool _isTotalLine(String text) {
    final List<String> totalKeywords = <String>['total', 'subtotal', 'tax', 'vat', 'tva', 'sum', 'balance', 'montant'];
    final String lowerText = text.toLowerCase();
    return totalKeywords.any((String keyword) => lowerText.contains(keyword));
  }

  /// Check if line contains common header words
  static bool _isCommonHeaderWord(String text) {
    final List<String> commonWords = <String>['receipt', 'invoice', 'bill', 'ticket', 'welcome', 'thank', 'facture'];
    final String lowerText = text.toLowerCase();
    return commonWords.any((String word) => lowerText.contains(word));
  }

  /// Check if line contains a price
  static bool _containsPrice(String text) {
    return RegExp(r'\$?€?[0-9,]+\.?\d{0,2}').hasMatch(text);
  }

  /// Check if line contains a date
  static bool _containsDate(String text) {
    return RegExp(r'\d{1,2}[/-]\d{1,2}[/-]\d{2,4}').hasMatch(text);
  }
}
