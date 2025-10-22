import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/logger.dart';

/// Service for managing app localization
class LocalizationService extends ChangeNotifier {
  Locale _currentLocale = const Locale('en', 'US');
  Map<String, String> _localizedStrings = <String, String>{};

  Locale get currentLocale => _currentLocale;

  /// Change app language
  Future<void> changeLanguage(Locale locale) async {
    _currentLocale = locale;
    await _loadLanguage();
    notifyListeners();
  }

  /// Load language file
  Future<void> _loadLanguage() async {
    try {
      final String languageCode = _currentLocale.languageCode;
      final String jsonString = await rootBundle.loadString('assets/lang/$languageCode.json');
      final Map<String, dynamic> jsonMap = json.decode(jsonString);

      _localizedStrings = jsonMap.map((String key, dynamic value) => MapEntry<String, String>(key, value.toString()));

      AppLogger.info('Loaded language: $languageCode');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to load language: ${_currentLocale.languageCode}', e, stackTrace);
      // Fallback to empty map if language file not found
      _localizedStrings = <String, String>{};
    }
  }

  /// Get translated string
  String translate(String key) {
    return _localizedStrings[key] ?? key;
  }

  /// Shorthand for translate
  String t(String key) => translate(key);
}

/// Extension for easy access to localization
extension LocalizationExtension on BuildContext {
  String translate(String key) {
    // This is a placeholder - in production you'd use a proper localization delegate
    return key;
  }

  String t(String key) => translate(key);
}
