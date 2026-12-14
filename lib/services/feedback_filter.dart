import '../config/categories.dart';
import '../models/feedback_entry.dart';

enum CategoryFilter {
  all('All Categories'),
  buildingInfrastructure('Building Infrastructure'),
  roads('Roads'),
  food('Food'),
  residentialCollege('Residential College'),
  healthcare('Healthcare'),
  academic('Academic'),
  coCurricular('Co-curricular'),
  uncategorised('Uncategorised');

  const CategoryFilter(this.label);

  final String label;

  bool matches(ClassificationCategory? category) {
    return switch (this) {
      CategoryFilter.all => true,
      CategoryFilter.buildingInfrastructure =>
        category == ClassificationCategory.buildingInfrastructure,
      CategoryFilter.roads => category == ClassificationCategory.roads,
      CategoryFilter.food => category == ClassificationCategory.food,
      CategoryFilter.residentialCollege =>
        category == ClassificationCategory.residentialCollege,
      CategoryFilter.healthcare =>
        category == ClassificationCategory.healthcare,
      CategoryFilter.academic => category == ClassificationCategory.academic,
      CategoryFilter.coCurricular =>
        category == ClassificationCategory.coCurricular,
      CategoryFilter.uncategorised => category == null,
    };
  }
}

enum SentimentFilter {
  all('All Sentiments'),
  positive('Positive'),
  negative('Negative'),
  neutral('Neutral');

  const SentimentFilter(this.label);

  final String label;

  bool matches(ClassificationSentiment sentiment) {
    return this == SentimentFilter.all || sentiment.apiValue == name;
  }
}

List<FeedbackEntry> filterFeedbackEntries(
  Iterable<FeedbackEntry> entries, {
  CategoryFilter category = CategoryFilter.all,
  SentimentFilter sentiment = SentimentFilter.all,
  String searchQuery = '',
}) {
  final query = searchQuery.trim().toLowerCase();
  final filtered = entries.where((entry) {
    final matchesCategory = category.matches(entry.classification.category);
    final matchesSentiment = sentiment.matches(entry.classification.sentiment);
    final matchesSearch =
        query.isEmpty ||
        entry.studentName.toLowerCase().contains(query) ||
        (entry.studentNumber?.toLowerCase().contains(query) ?? false) ||
        entry.faculty.toLowerCase().contains(query) ||
        entry.comment.toLowerCase().contains(query);
    return matchesCategory && matchesSentiment && matchesSearch;
  }).toList();

  filtered.sort((first, second) {
    return second.submittedAt.compareTo(first.submittedAt);
  });
  return filtered;
}
