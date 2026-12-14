import 'package:flutter_test/flutter_test.dart';

import 'package:campus_feedback_ai/config/categories.dart';
import 'package:campus_feedback_ai/models/classification_result.dart';

void main() {
  group('ClassificationResult.fromJson', () {
    test('parses a valid classification', () {
      final result = ClassificationResult.fromJson({
        'category': 'food',
        'sentiment': 'negative',
        'confidence_percent': 95,
      });

      expect(result.category, ClassificationCategory.food);
      expect(result.sentiment, ClassificationSentiment.negative);
      expect(result.confidencePercent, 95);
    });

    test('supports an uncategorised result', () {
      final result = ClassificationResult.fromJson({
        'category': null,
        'sentiment': 'neutral',
        'confidence_percent': 50,
      });

      expect(result.category, isNull);
      expect(result.categoryDisplayLabel, 'Uncategorised');
    });

    test('parses co-curricular feedback with neutral sentiment', () {
      final result = ClassificationResult.fromJson({
        'category': 'co_curricular',
        'sentiment': 'neutral',
        'confidence_percent': 95,
      });

      expect(result.category, ClassificationCategory.coCurricular);
      expect(result.sentiment, ClassificationSentiment.neutral);
    });

    test('normalizes recognized category and sentiment formatting', () {
      final result = ClassificationResult.fromJson({
        'category': '  Co-Curricular  ',
        'sentiment': ' NEUTRAL ',
        'confidence_percent': 95,
      });

      expect(result.category, ClassificationCategory.coCurricular);
      expect(result.sentiment, ClassificationSentiment.neutral);
    });

    test('parses a single surrounding Markdown JSON fence', () {
      final result = ClassificationResult.fromJsonString('''
```JSON
{"category":"co-curricular","sentiment":"neutral","confidence_percent":95}
```
''');

      expect(result.category, ClassificationCategory.coCurricular);
      expect(result.sentiment, ClassificationSentiment.neutral);
      expect(result.confidencePercent, 95);
    });

    test('rejects unsupported categories', () {
      expect(
        () => ClassificationResult.fromJson({
          'category': 'transport',
          'sentiment': 'neutral',
          'confidence_percent': 50,
        }),
        throwsFormatException,
      );
    });

    test('rejects unrelated category strings after normalization', () {
      expect(
        () => ClassificationResult.fromJson({
          'category': 'co-curricular complaint',
          'sentiment': 'neutral',
          'confidence_percent': 50,
        }),
        throwsFormatException,
      );
    });

    test('rejects unsupported sentiments', () {
      expect(
        () => ClassificationResult.fromJson({
          'category': 'food',
          'sentiment': 'mixed',
          'confidence_percent': 50,
        }),
        throwsFormatException,
      );
    });

    test('rejects missing required fields', () {
      expect(
        () => ClassificationResult.fromJson({
          'category': 'food',
          'sentiment': 'negative',
        }),
        throwsFormatException,
      );
    });

    test('rejects confidence outside the permitted range', () {
      for (final confidence in [-1, 101]) {
        expect(
          () => ClassificationResult.fromJson({
            'category': 'food',
            'sentiment': 'negative',
            'confidence_percent': confidence,
          }),
          throwsFormatException,
        );
      }
    });

    test('rejects non-integer confidence', () {
      expect(
        () => ClassificationResult.fromJson({
          'category': 'food',
          'sentiment': 'negative',
          'confidence_percent': 95.5,
        }),
        throwsFormatException,
      );
    });

    test('rejects malformed JSON', () {
      expect(
        () => ClassificationResult.fromJsonString('{"category":'),
        throwsFormatException,
      );
    });
  });
}
