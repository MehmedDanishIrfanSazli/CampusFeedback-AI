import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:campus_feedback_ai/config/api_config.dart';
import 'package:campus_feedback_ai/config/categories.dart';
import 'package:campus_feedback_ai/main.dart';
import 'package:campus_feedback_ai/models/classification_result.dart';
import 'package:campus_feedback_ai/models/feedback_entry.dart';
import 'package:campus_feedback_ai/services/classifier_service.dart';
import 'package:campus_feedback_ai/services/feedback_store.dart';

class DashboardTestTransport implements ApiTransport {
  DashboardTestTransport(this.response);

  ApiResponse response;
  int requestCount = 0;

  @override
  Future<ApiResponse> post(
    Uri uri, {
    required Map<String, String> headers,
    required String body,
    required Duration timeout,
  }) async {
    requestCount++;
    return response;
  }
}

ApiResponse dashboardCompletion({int statusCode = 200, String content = 'OK'}) {
  return ApiResponse(
    statusCode: statusCode,
    body: '{"choices":[{"message":{"content":"$content"}}]}',
  );
}

FeedbackEntry dashboardTestEntry({
  String id = 'dashboard-entry',
  String? name,
  String? comment,
  DateTime? submittedAt,
  ClassificationCategory? category = ClassificationCategory.academic,
  ClassificationSentiment sentiment = ClassificationSentiment.positive,
}) {
  return FeedbackEntry(
    submissionId: id,
    studentName: name ?? 'Student $id',
    studentNumber: null,
    faculty: 'Computing',
    comment: comment ?? 'Comment for $id',
    submittedAt: submittedAt ?? DateTime.utc(2026, 12, 14),
    classification: ClassificationResult(
      category: category,
      sentiment: sentiment,
      confidencePercent: 80,
    ),
  );
}

Future<void> pumpDashboard(
  WidgetTester tester, {
  FeedbackStore? store,
  ApiConfig? config,
  DashboardTestTransport? transport,
}) async {
  final apiConfig = config ?? ApiConfig();
  await tester.pumpWidget(
    CampusFeedbackApp(
      apiConfig: apiConfig,
      classifierService: ClassifierService(
        apiConfig: apiConfig,
        transport: transport ?? DashboardTestTransport(dashboardCompletion()),
      ),
      feedbackStore: store ?? InMemoryFeedbackStore(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('empty dashboard offers submission and omits empty charts', (
    WidgetTester tester,
  ) async {
    await pumpDashboard(tester);

    expect(find.text('CampusFeedback AI'), findsOneWidget);
    expect(find.text('Total Submissions'), findsOneWidget);
    expect(find.text('No feedback submissions yet'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('dashboard-empty-submit-button')),
      findsOneWidget,
    );
    expect(find.text('Sentiment Distribution'), findsNothing);
    expect(find.text('Feedback by Category'), findsNothing);
    expect(find.text('Not Configured'), findsOneWidget);
    final emptySubmitButton = find.byKey(
      const ValueKey('dashboard-empty-submit-button'),
    );
    await tester.ensureVisible(emptySubmitButton);
    await tester.pumpAndSettle();
    await tester.tap(emptySubmitButton);
    await tester.pumpAndSettle();
    expect(find.text('Submit feedback'), findsOneWidget);
  });

  testWidgets('dashboard statistics update reactively with store changes', (
    WidgetTester tester,
  ) async {
    final store = InMemoryFeedbackStore();
    await pumpDashboard(tester, store: store);

    await store.add(
      dashboardTestEntry(
        id: 'positive',
        sentiment: ClassificationSentiment.positive,
      ),
    );
    await store.add(
      dashboardTestEntry(
        id: 'negative',
        sentiment: ClassificationSentiment.negative,
        category: ClassificationCategory.food,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('dashboard-total-submissions')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('dashboard-positive-count')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(find.text('Sentiment Distribution'), findsOneWidget);
    final categoryChart = find.text('Feedback by Category');
    await tester.scrollUntilVisible(
      categoryChart,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('dashboard-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(categoryChart, findsOneWidget);
    expect(find.text('Uncategorised'), findsOneWidget);

    await store.delete('negative');
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('dashboard-scroll-view')),
      const Offset(0, 500),
    );
    await tester.pumpAndSettle();
    final totalCard = find.byKey(const ValueKey('dashboard-total-submissions'));
    await tester.scrollUntilVisible(
      totalCard,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('dashboard-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: totalCard, matching: find.text('1')),
      findsOneWidget,
    );
  });

  testWidgets('four tab destinations preserve form data and screen state', (
    WidgetTester tester,
  ) async {
    await pumpDashboard(tester);

    await tester.tap(find.byKey(const ValueKey('home-submit-feedback-button')));
    await tester.pumpAndSettle();
    final studentName = find.byKey(const ValueKey('student-name-field'));
    await tester.enterText(studentName, 'Preserved Student');

    await tester.tap(
      find.byKey(const ValueKey('home-feedback-history-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Feedback history'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-api-settings-button')));
    await tester.pumpAndSettle();
    expect(find.text('API Settings'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-submit-feedback-button')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(studentName).controller!.text,
      'Preserved Student',
    );

    await tester.tap(find.byKey(const ValueKey('navigation-dashboard')));
    await tester.pumpAndSettle();
    expect(find.text('CampusFeedback AI'), findsOneWidget);
  });

  testWidgets('API status advances, fails, and resets after config changes', (
    WidgetTester tester,
  ) async {
    final config = ApiConfig(
      serverUrl: 'https://service.example',
      model: 'qwen2.5:1.5b',
      apiToken: 'session-token',
    );
    final transport = DashboardTestTransport(dashboardCompletion());
    await pumpDashboard(tester, config: config, transport: transport);

    expect(find.text('Configured but Not Verified'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-api-settings-button')));
    await tester.pumpAndSettle();
    final testButton = find.text('Test connection');
    await tester.scrollUntilVisible(
      testButton,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('settings-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(of: testButton, matching: find.byType(OutlinedButton)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Connection successful.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('navigation-dashboard')));
    await tester.pumpAndSettle();
    expect(find.text('Connected'), findsOneWidget);

    config.model = 'changed-model';
    await tester.pumpAndSettle();
    expect(find.text('Configured but Not Verified'), findsOneWidget);

    transport.response = dashboardCompletion(statusCode: 401);
    await tester.tap(find.byKey(const ValueKey('home-api-settings-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      testButton,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('settings-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(of: testButton, matching: find.byType(OutlinedButton)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Authentication failed'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('navigation-dashboard')));
    await tester.pumpAndSettle();
    expect(find.text('Connection Failed'), findsOneWidget);

    config.apiToken = 'rotated-session-token';
    await tester.pumpAndSettle();
    expect(find.text('Configured but Not Verified'), findsOneWidget);
    expect(transport.requestCount, 2);
  });

  testWidgets('recent feedback opens saved result without another request', (
    WidgetTester tester,
  ) async {
    final store = InMemoryFeedbackStore();
    await store.add(
      dashboardTestEntry(
        id: 'latest',
        name: 'Latest Student',
        submittedAt: DateTime.utc(2026, 12, 14, 12),
      ),
    );
    await store.add(
      dashboardTestEntry(
        id: 'older',
        name: 'Older Student',
        submittedAt: DateTime.utc(2026, 12, 14, 11),
      ),
    );
    final transport = DashboardTestTransport(dashboardCompletion());
    await pumpDashboard(tester, store: store, transport: transport);

    final latestEntry = find.byKey(const ValueKey('dashboard-recent-latest'));
    await tester.scrollUntilVisible(
      latestEntry,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('dashboard-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(latestEntry);
    await tester.pumpAndSettle();
    expect(find.text('Latest Student'), findsOneWidget);
    expect(find.text('Classification result'), findsOneWidget);
    expect(transport.requestCount, 0);

    final returnHome = find.byKey(const ValueKey('return-home-button'));
    await tester.scrollUntilVisible(
      returnHome,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('result-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(returnHome);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('dashboard-scroll-view')),
      const Offset(0, 500),
    );
    await tester.pumpAndSettle();
    expect(find.text('CampusFeedback AI'), findsOneWidget);
    final viewAll = find.byKey(const ValueKey('dashboard-view-all-button'));
    await tester.scrollUntilVisible(
      viewAll,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('dashboard-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(viewAll);
    await tester.pumpAndSettle();
    expect(find.text('Feedback history'), findsOneWidget);
  });

  testWidgets('dashboard handles local storage failures', (
    WidgetTester tester,
  ) async {
    final store = PersistentFeedbackStore(
      directoryProvider: () async {
        throw const FileSystemException('private storage detail');
      },
    );
    await pumpDashboard(tester, store: store);

    expect(
      find.textContaining('Saved feedback could not be read'),
      findsOneWidget,
    );
    expect(find.textContaining('private storage detail'), findsNothing);
    expect(
      find.byKey(const ValueKey('dashboard-retry-storage-button')),
      findsOneWidget,
    );
  });

  testWidgets('dashboard has no layout overflow on a narrow device', (
    WidgetTester tester,
  ) async {
    final originalSize = tester.view.physicalSize;
    final originalPixelRatio = tester.view.devicePixelRatio;
    addTearDown(() {
      tester.view.physicalSize = originalSize;
      tester.view.devicePixelRatio = originalPixelRatio;
    });
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;

    final store = InMemoryFeedbackStore();
    for (var index = 0; index < 3; index++) {
      await store.add(
        dashboardTestEntry(
          id: '$index',
          comment: 'A longer comment to exercise dashboard card wrapping.',
          category: index == 0 ? null : ClassificationCategory.coCurricular,
          sentiment: ClassificationSentiment.values[index],
        ),
      );
    }

    await pumpDashboard(tester, store: store);
    final initialLayoutError = tester.takeException();
    expect(initialLayoutError, isNull);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
