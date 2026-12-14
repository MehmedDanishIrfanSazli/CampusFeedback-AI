import 'dart:async';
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

class NoRequestTransport implements ApiTransport {
  int requestCount = 0;

  @override
  Future<ApiResponse> post(
    Uri uri, {
    required Map<String, String> headers,
    required String body,
    required Duration timeout,
  }) async {
    requestCount++;
    throw StateError('History must not send requests.');
  }
}

class ControlledLoadingStore extends ChangeNotifier implements FeedbackStore {
  final Completer<void> _loading = Completer<void>();
  final List<FeedbackEntry> _entries = [];
  bool _isLoading = true;

  @override
  List<FeedbackEntry> get entries => List.unmodifiable(_entries);

  @override
  bool get isLoading => _isLoading;

  @override
  bool get canManageRecords => !_isLoading;

  @override
  String? get storageError => null;

  @override
  Future<void> load() => _loading.future;

  @override
  Future<void> retryStorage() => load();

  @override
  Future<void> add(FeedbackEntry entry) async {}

  @override
  Future<void> delete(String submissionId) async {}

  @override
  Future<void> clear() async {}

  void finishLoading() {
    _isLoading = false;
    _loading.complete();
    notifyListeners();
  }
}

FeedbackEntry historyEntry({
  String id = 'history-1',
  String name = 'Morgan Lee',
  String comment = 'A sample history comment.',
  ClassificationCategory? category = ClassificationCategory.academic,
  ClassificationSentiment sentiment = ClassificationSentiment.negative,
  DateTime? submittedAt,
}) {
  return FeedbackEntry(
    submissionId: id,
    studentName: name,
    studentNumber: 'ST-204',
    faculty: 'Computing',
    comment: comment,
    submittedAt: submittedAt ?? DateTime.utc(2026, 12, 14, 8),
    classification: ClassificationResult(
      category: category,
      sentiment: sentiment,
      confidencePercent: 82,
    ),
  );
}

Future<void> openHistory(
  WidgetTester tester, {
  required FeedbackStore store,
  required NoRequestTransport transport,
}) async {
  final config = ApiConfig(apiToken: 'test-token');
  await tester.pumpWidget(
    CampusFeedbackApp(
      apiConfig: config,
      classifierService: ClassifierService(
        apiConfig: config,
        transport: transport,
      ),
      feedbackStore: store,
    ),
  );
  final historyButton = find.byKey(
    const ValueKey('home-feedback-history-button'),
  );
  await tester.tap(historyButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows an empty state and keeps all category choices available', (
    WidgetTester tester,
  ) async {
    final transport = NoRequestTransport();
    await openHistory(
      tester,
      store: InMemoryFeedbackStore(),
      transport: transport,
    );

    expect(find.text('No feedback submissions yet'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('category-filter')));
    await tester.pumpAndSettle();
    for (final label in [
      'All Categories',
      'Building Infrastructure',
      'Roads',
      'Food',
      'Residential College',
      'Healthcare',
      'Academic',
      'Co-curricular',
      'Uncategorised',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    expect(transport.requestCount, 0);
  });

  testWidgets('search with no matches offers a reset action', (
    WidgetTester tester,
  ) async {
    final store = InMemoryFeedbackStore();
    await store.add(historyEntry());
    await openHistory(tester, store: store, transport: NoRequestTransport());

    await tester.enterText(
      find.byKey(const ValueKey('history-search-field')),
      'not in this record',
    );
    await tester.pumpAndSettle();
    expect(find.text('No results match your search'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('clear-history-filters-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Morgan Lee'), findsOneWidget);
  });

  testWidgets('deletes one record and clears all after confirmation', (
    WidgetTester tester,
  ) async {
    final store = InMemoryFeedbackStore();
    await store.add(historyEntry());
    await store.add(historyEntry(id: 'history-2', name: 'Jordan Tan'));
    await openHistory(tester, store: store, transport: NoRequestTransport());

    await tester.tap(find.byKey(const ValueKey('delete-entry-history-1')));
    await tester.pumpAndSettle();
    expect(find.text('Delete feedback?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('confirm-delete-feedback-button')),
    );
    await tester.pumpAndSettle();
    expect(store.entries.map((entry) => entry.submissionId), ['history-2']);

    await tester.tap(find.byKey(const ValueKey('clear-all-feedback-button')));
    await tester.pumpAndSettle();
    expect(find.text('Clear all feedback?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('confirm-clear-feedback-button')),
    );
    await tester.pumpAndSettle();
    expect(store.entries, isEmpty);
    expect(find.text('No feedback submissions yet'), findsOneWidget);
  });

  testWidgets('opens saved results without making another API request', (
    WidgetTester tester,
  ) async {
    final store = InMemoryFeedbackStore();
    await store.add(
      historyEntry(category: null, sentiment: ClassificationSentiment.neutral),
    );
    final transport = NoRequestTransport();
    await openHistory(tester, store: store, transport: transport);

    await tester.tap(
      find.byKey(const ValueKey('open-history-entry-history-1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Classification result'), findsOneWidget);
    expect(find.text('Morgan Lee'), findsOneWidget);
    expect(find.text('Uncategorised'), findsOneWidget);
    expect(find.text('Neutral'), findsOneWidget);
    expect(transport.requestCount, 0);

    final returnHome = find.byKey(const ValueKey('return-home-button'));
    await tester.scrollUntilVisible(
      returnHome,
      200,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('result-scroll-view')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(returnHome);
    await tester.pumpAndSettle();
    expect(find.text('CampusFeedback AI'), findsOneWidget);
  });

  testWidgets('shows the local storage loading state', (
    WidgetTester tester,
  ) async {
    final store = ControlledLoadingStore();
    final transport = NoRequestTransport();
    final config = ApiConfig(apiToken: 'test-token');
    await tester.pumpWidget(
      CampusFeedbackApp(
        apiConfig: config,
        classifierService: ClassifierService(
          apiConfig: config,
          transport: transport,
        ),
        feedbackStore: store,
      ),
    );
    final historyButton = find.byKey(
      const ValueKey('home-feedback-history-button'),
    );
    await tester.scrollUntilVisible(
      historyButton,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(historyButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Loading saved feedback...'), findsOneWidget);
    store.finishLoading();
    await tester.pumpAndSettle();
    expect(find.text('No feedback submissions yet'), findsOneWidget);
  });

  testWidgets('shows storage read failures without crashing', (
    WidgetTester tester,
  ) async {
    final store = PersistentFeedbackStore(
      directoryProvider: () async {
        throw FileSystemException('private storage detail');
      },
    );
    final transport = NoRequestTransport();
    await openHistory(tester, store: store, transport: transport);

    expect(
      find.textContaining('Saved feedback could not be read'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('retry-storage-button')), findsOneWidget);
    expect(find.textContaining('private storage detail'), findsNothing);
  });
}
