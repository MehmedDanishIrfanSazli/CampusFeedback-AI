import '../config/categories.dart';
import '../models/feedback_entry.dart';

class DashboardStatistics {
  const DashboardStatistics({
    required this.totalSubmissions,
    required this.sentimentCounts,
    required this.categoryCounts,
  });

  factory DashboardStatistics.fromEntries(Iterable<FeedbackEntry> entries) {
    final sentimentCounts = {
      for (final sentiment in ClassificationSentiment.values) sentiment: 0,
    };
    final categoryCounts = <ClassificationCategory?, int>{
      for (final category in ClassificationCategory.values) category: 0,
      null: 0,
    };
    var totalSubmissions = 0;

    for (final entry in entries) {
      totalSubmissions++;
      final classification = entry.classification;
      sentimentCounts.update(classification.sentiment, (count) => count + 1);
      categoryCounts.update(classification.category, (count) => count + 1);
    }

    return DashboardStatistics(
      totalSubmissions: totalSubmissions,
      sentimentCounts: Map.unmodifiable(sentimentCounts),
      categoryCounts: Map.unmodifiable(categoryCounts),
    );
  }

  final int totalSubmissions;
  final Map<ClassificationSentiment, int> sentimentCounts;
  final Map<ClassificationCategory?, int> categoryCounts;

  int countForSentiment(ClassificationSentiment sentiment) {
    return sentimentCounts[sentiment] ?? 0;
  }

  int countForCategory(ClassificationCategory? category) {
    return categoryCounts[category] ?? 0;
  }
}

List<FeedbackEntry> recentFeedbackEntries(
  Iterable<FeedbackEntry> entries, {
  int limit = 5,
}) {
  final recent = entries.toList()
    ..sort((first, second) {
      return second.submittedAt.compareTo(first.submittedAt);
    });
  return recent.take(limit).toList();
}
