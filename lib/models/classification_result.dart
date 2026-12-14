import 'dart:convert';

import '../config/categories.dart';

class ClassificationResult {
  const ClassificationResult({
    required this.category,
    required this.sentiment,
    required this.confidencePercent,
  });

  final ClassificationCategory? category;
  final ClassificationSentiment sentiment;

  String get categoryDisplayLabel => category?.displayLabel ?? 'Uncategorised';

  /// Model-estimated confidence, not verified classification accuracy.
  final int confidencePercent;

  static final RegExp _jsonCodeFence = RegExp(
    r'^```(?:json)?[ \t]*\r?\n([\s\S]*?)\r?\n[ \t]*```$',
    caseSensitive: false,
  );

  static Object? decodeJson(String source) {
    final trimmed = source.trim();
    final match = _jsonCodeFence.firstMatch(trimmed);
    final jsonSource = match?.group(1)?.trim() ?? trimmed;
    return jsonDecode(jsonSource);
  }

  factory ClassificationResult.fromJsonString(String source) {
    final decoded = decodeJson(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Classification response must be an object.');
    }
    return ClassificationResult.fromJson(decoded);
  }

  factory ClassificationResult.fromJson(Map<String, dynamic> json) {
    const requiredFields = {'category', 'sentiment', 'confidence_percent'};
    if (!json.keys.toSet().containsAll(requiredFields)) {
      throw const FormatException('Classification response is missing fields.');
    }

    final category = ClassificationCategory.fromApiValue(json['category']);
    final sentiment = ClassificationSentiment.fromApiValue(json['sentiment']);
    final confidence = json['confidence_percent'];
    if (confidence is! int || confidence < 0 || confidence > 100) {
      throw const FormatException('Invalid classification confidence.');
    }

    return ClassificationResult(
      category: category,
      sentiment: sentiment,
      confidencePercent: confidence,
    );
  }
}
