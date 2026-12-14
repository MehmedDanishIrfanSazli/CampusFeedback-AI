import 'package:flutter_test/flutter_test.dart';

import 'package:campus_feedback_ai/config/categories.dart';
import 'package:campus_feedback_ai/models/classification_result.dart';
import 'package:campus_feedback_ai/models/feedback_entry.dart';
import 'package:campus_feedback_ai/services/dashboard_statistics.dart';

FeedbackEntry dashboardEntry({
  String id = 'entry-1',
  DateTime? submittedAt,
  ClassificationCategory? category = ClassificationCategory.food,
  ClassificationSentiment sentiment = ClassificationSentiment.positive,
}) {
  return FeedbackEntry(
    submissionId: id,
    studentName: 'Student $id',
    studentNumber: null,
    faculty: 'Computing',
    comment: 'Feedback $id',
    submittedAt: submittedAt ?? DateTime.utc(2026, 12, 14),
    classification: ClassificationResult(
      category: category,
      sentiment: sentiment,
      confidencePercent: 80,
    ),
  );
}

void main() {
  group('DashboardStatistics', () {
    test('calculates total and sentiment counts from feedback entries', () {
      final statistics = DashboardStatistics.fromEntries([
        dashboardEntry(id: '1', sentiment: ClassificationSentiment.positive),
        dashboardEntry(id: '2', sentiment: ClassificationSentiment.negative),
        dashboardEntry(id: '3', sentiment: ClassificationSentiment.negative),
        dashboardEntry(id: '4', sentiment: ClassificationSentiment.neutral),
      ]);

      expect(statistics.totalSubmissions, 4);
      expect(statistics.countForSentiment(ClassificationSentiment.positive), 1);
      expect(statistics.countForSentiment(ClassificationSentiment.negative), 2);
      expect(statistics.countForSentiment(ClassificationSentiment.neutral), 1);
    });

    test('counts every category, including empty and uncategorised', () {
      final statistics = DashboardStatistics.fromEntries([
        dashboardEntry(id: '1', category: ClassificationCategory.coCurricular),
        dashboardEntry(id: '2', category: null),
        dashboardEntry(id: '3', category: ClassificationCategory.food),
      ]);

      expect(
        statistics.countForCategory(ClassificationCategory.coCurricular),
        1,
      );
      expect(statistics.countForCategory(null), 1);
      expect(statistics.countForCategory(ClassificationCategory.food), 1);
      for (final category in ClassificationCategory.values) {
        expect(statistics.categoryCounts, contains(category));
      }
      expect(statistics.categoryCounts, contains(null));
      expect(statistics.countForCategory(ClassificationCategory.roads), 0);
    });

    test(
      'empty statistics have zero counts for all sentiments and categories',
      () {
        final statistics = DashboardStatistics.fromEntries([]);

        expect(statistics.totalSubmissions, 0);
        expect(statistics.sentimentCounts.values, everyElement(0));
        expect(statistics.categoryCounts.values, everyElement(0));
      },
    );
  });

  test('returns at most five entries ordered newest first', () {
    final entries = List.generate(
      7,
      (index) => dashboardEntry(
        id: '$index',
        submittedAt: DateTime.utc(2026, 12, 14).add(Duration(minutes: index)),
      ),
    );

    final recent = recentFeedbackEntries(entries);

    expect(recent, hasLength(5));
    expect(recent.map((entry) => entry.submissionId), [
      '6',
      '5',
      '4',
      '3',
      '2',
    ]);
  });
}
