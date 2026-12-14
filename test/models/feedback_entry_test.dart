import 'package:flutter_test/flutter_test.dart';

import 'package:campus_feedback_ai/config/categories.dart';
import 'package:campus_feedback_ai/models/classification_result.dart';
import 'package:campus_feedback_ai/models/feedback_entry.dart';

void main() {
  test('serializes and restores the complete feedback entry', () {
    final entry = FeedbackEntry(
      submissionId: 'entry-1',
      studentName: 'Alex Student',
      studentNumber: '000123',
      faculty: 'Engineering',
      comment: 'The campus road needs repair.',
      submittedAt: DateTime.utc(2026, 12, 14, 8, 30),
      classification: const ClassificationResult(
        category: ClassificationCategory.roads,
        sentiment: ClassificationSentiment.negative,
        confidencePercent: 87,
      ),
    );

    final restored = FeedbackEntry.fromJson(entry.toJson());

    expect(restored.submissionId, entry.submissionId);
    expect(restored.studentName, entry.studentName);
    expect(restored.studentNumber, entry.studentNumber);
    expect(restored.faculty, entry.faculty);
    expect(restored.comment, entry.comment);
    expect(restored.submittedAt, entry.submittedAt);
    expect(restored.classification.category, ClassificationCategory.roads);
    expect(restored.classification.sentiment, ClassificationSentiment.negative);
    expect(restored.classification.confidencePercent, 87);
  });

  test('round-trips an optional student number and uncategorised result', () {
    final entry = FeedbackEntry(
      submissionId: 'entry-2',
      studentName: 'Alex Student',
      studentNumber: null,
      faculty: 'Science',
      comment: 'A general comment.',
      submittedAt: DateTime.utc(2026, 12, 14),
      classification: const ClassificationResult(
        category: null,
        sentiment: ClassificationSentiment.neutral,
        confidencePercent: 55,
      ),
    );

    final restored = FeedbackEntry.fromJson(entry.toJson());

    expect(restored.studentNumber, isNull);
    expect(restored.classification.category, isNull);
    expect(restored.classification.categoryDisplayLabel, 'Uncategorised');
  });

  test('generates unique submission IDs', () {
    final first = FeedbackEntry.create(
      studentName: 'Alex',
      studentNumber: null,
      faculty: 'Science',
      comment: 'Comment one.',
      classification: const ClassificationResult(
        category: null,
        sentiment: ClassificationSentiment.neutral,
        confidencePercent: 20,
      ),
    );
    final second = FeedbackEntry.create(
      studentName: 'Alex',
      studentNumber: null,
      faculty: 'Science',
      comment: 'Comment two.',
      classification: const ClassificationResult(
        category: null,
        sentiment: ClassificationSentiment.neutral,
        confidencePercent: 20,
      ),
    );

    expect(first.submissionId, isNot(second.submissionId));
  });

  test('rejects invalid serialized values', () {
    expect(
      () => FeedbackEntry.fromJson({
        ...FeedbackEntry(
          submissionId: 'entry-3',
          studentName: 'Alex',
          studentNumber: null,
          faculty: 'Science',
          comment: 'Comment.',
          submittedAt: DateTime.utc(2026),
          classification: const ClassificationResult(
            category: ClassificationCategory.food,
            sentiment: ClassificationSentiment.positive,
            confidencePercent: 75,
          ),
        ).toJson(),
        'classification': {'category': 'other'},
      }),
      throwsFormatException,
    );
  });
}
