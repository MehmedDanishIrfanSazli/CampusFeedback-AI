import 'package:flutter_test/flutter_test.dart';

import 'package:campus_feedback_ai/config/categories.dart';
import 'package:campus_feedback_ai/models/classification_result.dart';
import 'package:campus_feedback_ai/models/feedback_entry.dart';
import 'package:campus_feedback_ai/services/feedback_filter.dart';

FeedbackEntry entry({
  required String id,
  required String name,
  String? studentNumber,
  required String faculty,
  required String comment,
  required ClassificationCategory? category,
  required ClassificationSentiment sentiment,
  required DateTime date,
}) {
  return FeedbackEntry(
    submissionId: id,
    studentName: name,
    studentNumber: studentNumber,
    faculty: faculty,
    comment: comment,
    submittedAt: date,
    classification: ClassificationResult(
      category: category,
      sentiment: sentiment,
      confidencePercent: 80,
    ),
  );
}

final sampleEntries = [
  entry(
    id: 'food-negative',
    name: 'Jamie',
    studentNumber: 'S-100',
    faculty: 'Engineering',
    comment: 'Cold cafeteria meals',
    category: ClassificationCategory.food,
    sentiment: ClassificationSentiment.negative,
    date: DateTime.utc(2026, 12, 12),
  ),
  entry(
    id: 'roads-positive',
    name: 'Alex',
    studentNumber: 'S-200',
    faculty: 'Science',
    comment: 'The new road is smooth',
    category: ClassificationCategory.roads,
    sentiment: ClassificationSentiment.positive,
    date: DateTime.utc(2026, 12, 14),
  ),
  entry(
    id: 'uncategorised-neutral',
    name: 'Taylor',
    faculty: 'Arts',
    comment: 'A general suggestion',
    category: null,
    sentiment: ClassificationSentiment.neutral,
    date: DateTime.utc(2026, 12, 13),
  ),
];

void main() {
  test(
    'filters by category and keeps every category in the filter options',
    () {
      final filtered = filterFeedbackEntries(
        sampleEntries,
        category: CategoryFilter.food,
      );

      expect(filtered.map((item) => item.submissionId), ['food-negative']);
      expect(CategoryFilter.values, hasLength(9));
      expect(
        CategoryFilter.values.map((filter) => filter.label),
        containsAll([
          'Building Infrastructure',
          'Roads',
          'Food',
          'Residential College',
          'Healthcare',
          'Academic',
          'Co-curricular',
          'Uncategorised',
        ]),
      );
    },
  );

  test('filters by sentiment independently', () {
    final filtered = filterFeedbackEntries(
      sampleEntries,
      sentiment: SentimentFilter.positive,
    );

    expect(filtered.map((item) => item.submissionId), ['roads-positive']);
  });

  test('combines category and sentiment filters', () {
    final filtered = filterFeedbackEntries(
      sampleEntries,
      category: CategoryFilter.food,
      sentiment: SentimentFilter.negative,
    );

    expect(filtered.map((item) => item.submissionId), ['food-negative']);
    expect(
      filterFeedbackEntries(
        sampleEntries,
        category: CategoryFilter.food,
        sentiment: SentimentFilter.positive,
      ),
      isEmpty,
    );
  });

  test('filters uncategorised entries', () {
    final filtered = filterFeedbackEntries(
      sampleEntries,
      category: CategoryFilter.uncategorised,
    );

    expect(filtered.map((item) => item.submissionId), [
      'uncategorised-neutral',
    ]);
  });

  test(
    'searches name, student number, faculty and comment case-insensitively',
    () {
      expect(
        filterFeedbackEntries(
          sampleEntries,
          searchQuery: 'JAMIE',
        ).single.submissionId,
        'food-negative',
      );
      expect(
        filterFeedbackEntries(
          sampleEntries,
          searchQuery: 's-200',
        ).single.submissionId,
        'roads-positive',
      );
      expect(
        filterFeedbackEntries(
          sampleEntries,
          searchQuery: 'arts',
        ).single.submissionId,
        'uncategorised-neutral',
      );
      expect(
        filterFeedbackEntries(
          sampleEntries,
          searchQuery: 'CAFETERIA',
        ).single.submissionId,
        'food-negative',
      );
    },
  );

  test(
    'combines search with classification filters and resets to all entries',
    () {
      final filtered = filterFeedbackEntries(
        sampleEntries,
        category: CategoryFilter.food,
        sentiment: SentimentFilter.negative,
        searchQuery: 'cold',
      );
      final reset = filterFeedbackEntries(sampleEntries);

      expect(filtered.map((item) => item.submissionId), ['food-negative']);
      expect(reset, hasLength(sampleEntries.length));
      expect(reset.first.submissionId, 'roads-positive');
    },
  );
}
