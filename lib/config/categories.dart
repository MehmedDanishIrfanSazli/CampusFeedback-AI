enum ClassificationCategory {
  buildingInfrastructure(
    'building_infrastructure',
    'Building Infrastructure',
    'Buildings, classrooms, facilities, and campus utilities.',
  ),
  roads(
    'roads',
    'Roads',
    'Campus roads, pathways, sidewalks, and traffic access.',
  ),
  food(
    'food',
    'Food',
    'Food quality, dining services, cafeterias, and food availability.',
  ),
  residentialCollege(
    'residential_college',
    'Residential College',
    'Student housing, hostel rooms, and residential college services.',
  ),
  healthcare(
    'healthcare',
    'Healthcare',
    'Campus medical care, health services, and wellbeing support.',
  ),
  academic(
    'academic',
    'Academic',
    'Teaching, courses, assessments, and academic administration.',
  ),
  coCurricular(
    'co_curricular',
    'Co-curricular',
    'Clubs, student activities, sports, and events outside coursework.',
  );

  const ClassificationCategory(this.apiValue, this.displayLabel, this.meaning);

  final String apiValue;
  final String displayLabel;
  final String meaning;

  static const Map<String, String> _apiAliases = {
    'building infrastructure': 'building_infrastructure',
    'building-infrastructure': 'building_infrastructure',
    'residential college': 'residential_college',
    'residential-college': 'residential_college',
    'co-curricular': 'co_curricular',
    'co curricular': 'co_curricular',
  };

  static String normalizeApiValue(String value) {
    final normalized = value.trim().toLowerCase();
    return _apiAliases[normalized] ?? normalized;
  }

  static ClassificationCategory? fromApiValue(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is String) {
      final normalized = normalizeApiValue(value);
      for (final category in values) {
        if (category.apiValue == normalized) {
          return category;
        }
      }
    }
    throw FormatException('Unsupported classification category.');
  }
}

enum ClassificationSentiment {
  positive('positive', 'Positive'),
  negative('negative', 'Negative'),
  neutral('neutral', 'Neutral');

  const ClassificationSentiment(this.apiValue, this.displayLabel);

  final String apiValue;
  final String displayLabel;

  static ClassificationSentiment fromApiValue(Object? value) {
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      for (final sentiment in values) {
        if (sentiment.apiValue == normalized) {
          return sentiment;
        }
      }
    }
    throw FormatException('Unsupported classification sentiment.');
  }
}
