import 'classification_result.dart';

class FeedbackEntry {
  const FeedbackEntry({
    required this.submissionId,
    required this.studentName,
    required this.studentNumber,
    required this.faculty,
    required this.comment,
    required this.submittedAt,
    required this.classification,
  });

  static int _nextId = 0;

  final String submissionId;
  final String studentName;
  final String? studentNumber;
  final String faculty;
  final String comment;
  final DateTime submittedAt;
  final ClassificationResult classification;

  factory FeedbackEntry.create({
    required String studentName,
    required String? studentNumber,
    required String faculty,
    required String comment,
    required ClassificationResult classification,
    DateTime? submittedAt,
  }) {
    final date = (submittedAt ?? DateTime.now()).toUtc();
    final sequence = _nextId++;
    return FeedbackEntry(
      submissionId: '${date.microsecondsSinceEpoch}-$sequence',
      studentName: studentName,
      studentNumber: studentNumber,
      faculty: faculty,
      comment: comment,
      submittedAt: date,
      classification: classification,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'submission_id': submissionId,
      'student_name': studentName,
      'student_number': studentNumber,
      'faculty': faculty,
      'comment': comment,
      'submitted_at': submittedAt.toIso8601String(),
      'classification': {
        'category': classification.category?.apiValue,
        'sentiment': classification.sentiment.apiValue,
        'confidence_percent': classification.confidencePercent,
      },
    };
  }

  factory FeedbackEntry.fromJson(Map<String, dynamic> json) {
    const requiredFields = {
      'submission_id',
      'student_name',
      'student_number',
      'faculty',
      'comment',
      'submitted_at',
      'classification',
    };
    if (!json.keys.toSet().containsAll(requiredFields)) {
      throw const FormatException('Feedback entry is missing fields.');
    }

    final submissionId = json['submission_id'];
    final studentName = json['student_name'];
    final studentNumber = json['student_number'];
    final faculty = json['faculty'];
    final comment = json['comment'];
    final submittedAtValue = json['submitted_at'];
    final classificationJson = json['classification'];

    if (submissionId is! String ||
        submissionId.isEmpty ||
        studentName is! String ||
        (studentNumber != null && studentNumber is! String) ||
        faculty is! String ||
        comment is! String ||
        submittedAtValue is! String ||
        classificationJson is! Map<String, dynamic>) {
      throw const FormatException('Feedback entry contains invalid fields.');
    }

    final submittedAt = DateTime.tryParse(submittedAtValue);
    if (submittedAt == null) {
      throw const FormatException('Feedback entry has an invalid date.');
    }

    return FeedbackEntry(
      submissionId: submissionId,
      studentName: studentName,
      studentNumber: studentNumber as String?,
      faculty: faculty,
      comment: comment,
      submittedAt: submittedAt,
      classification: ClassificationResult.fromJson(classificationJson),
    );
  }
}
