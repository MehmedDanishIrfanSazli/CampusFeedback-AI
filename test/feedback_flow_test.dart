import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:campus_feedback_ai/config/api_config.dart';
import 'package:campus_feedback_ai/main.dart';
import 'package:campus_feedback_ai/services/classifier_service.dart';
import 'package:campus_feedback_ai/services/feedback_store.dart';

typedef ApiHandler = Future<ApiResponse> Function(
  Uri uri,
  Map<String, String> headers,
  String body,
);

class MockApiTransport implements ApiTransport {
  MockApiTransport(this.handler);

  ApiHandler handler;
  int requestCount = 0;
  String? lastBody;
  Map<String, String>? lastHeaders;

  @override
  Future<ApiResponse> post(
    Uri uri, {
    required Map<String, String> headers,
    required String body,
    required Duration timeout,
  }) {
    requestCount++;
    lastBody = body;
    lastHeaders = headers;
    return handler(uri, headers, body);
  }
}

ApiResponse modelResponse({
  String content =
      '{"category":"food","sentiment":"negative","confidence_percent":94}',
  int statusCode = 200,
}) {
  return ApiResponse(
    statusCode: statusCode,
    body: jsonEncode({
      'choices': [
        {
          'message': {'content': content},
        },
      ],
    }),
  );
}

Future<void> openFeedbackForm(
  WidgetTester tester, {
  required ApiConfig config,
  required MockApiTransport transport,
  FeedbackStore? store,
}) async {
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
  await tester.tap(find.byKey(const ValueKey('home-submit-feedback-button')));
  await tester.pumpAndSettle();
}

Future<void> enterFeedback(
  WidgetTester tester, {
  String name = '  Jamie Student  ',
  String studentNumber = '',
  String faculty = '  Science  ',
  String comment = '  The cafeteria food is cold.  ',
}) async {
  final fields = <String, String>{
    'student-name-field': name,
    'student-number-field': studentNumber,
    'faculty-field': faculty,
    'comment-field': comment,
  };
  for (final entry in fields.entries) {
    final finder = find.byKey(ValueKey(entry.key));
    await tester.ensureVisible(finder);
    await tester.enterText(finder, entry.value);
  }
}

Future<void> submitFeedback(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('analyse-feedback-button'));
  await tester.scrollUntilVisible(
    button,
    160,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey('feedback-form-scroll-view')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(button);
}

void main() {
  group('Feedback classification flow', () {
    testWidgets('validates required fields before making a request', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: 'test-token');
      final transport = MockApiTransport((_, _, _) async => modelResponse());
      await openFeedbackForm(tester, config: config, transport: transport);

      await submitFeedback(tester);
      await tester.pump();

      expect(find.text('Enter your name.'), findsOneWidget);
      expect(find.text('Enter your faculty.'), findsOneWidget);
      expect(find.text('Enter your feedback.'), findsOneWidget);
      expect(transport.requestCount, 0);
    });

    testWidgets('submits only faculty and comment and displays the result', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: 'test-token');
      final transport = MockApiTransport((_, _, _) async => modelResponse());
      final store = InMemoryFeedbackStore();
      await openFeedbackForm(
        tester,
        config: config,
        transport: transport,
        store: store,
      );
      await enterFeedback(tester, studentNumber: '  000123  ');
      await submitFeedback(tester);
      await tester.pumpAndSettle();

      expect(find.text('Jamie Student'), findsOneWidget);
      expect(find.text('Science'), findsOneWidget);
      expect(find.text('The cafeteria food is cold.'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Negative'), findsOneWidget);
      expect(find.text('Estimated AI confidence'), findsOneWidget);
      expect(find.text('94%'), findsOneWidget);
      expect(find.textContaining('Submitted '), findsOneWidget);
      expect(store.entries, hasLength(1));
      expect(store.entries.single.studentNumber, '000123');
      expect(store.entries.single.studentName, 'Jamie Student');
      expect(store.entries.single.faculty, 'Science');
      expect(store.entries.single.comment, 'The cafeteria food is cold.');

      final requestBody =
          jsonDecode(transport.lastBody!) as Map<String, dynamic>;
      final messages = requestBody['messages'] as List<dynamic>;
      final userContent = jsonDecode(messages[1]['content'] as String);
      expect(userContent, {
        'faculty': 'Science',
        'comment': 'The cafeteria food is cold.',
      });
      expect(transport.lastBody, isNot(contains('Jamie Student')));
      expect(transport.lastBody, isNot(contains('000123')));
    });

    testWidgets('accepts an optional student number and shows Uncategorised', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: 'test-token');
      final transport = MockApiTransport(
        (_, _, _) async => modelResponse(
          content:
              '{"category":null,"sentiment":"neutral","confidence_percent":71}',
        ),
      );
      final store = InMemoryFeedbackStore();
      await openFeedbackForm(
        tester,
        config: config,
        transport: transport,
        store: store,
      );
      await enterFeedback(tester);
      await submitFeedback(tester);
      await tester.pumpAndSettle();

      expect(find.text('Uncategorised'), findsOneWidget);
      expect(find.text('Neutral'), findsOneWidget);
      expect(store.entries.single.studentNumber, isNull);
    });

    testWidgets('shows loading and prevents duplicate submissions', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: 'test-token');
      final store = InMemoryFeedbackStore();
      final response = Completer<ApiResponse>();
      final transport = MockApiTransport((_, _, _) => response.future);
      await openFeedbackForm(
        tester,
        config: config,
        transport: transport,
        store: store,
      );
      await enterFeedback(tester);
      final button = find.byKey(const ValueKey('analyse-feedback-button'));
      await tester.scrollUntilVisible(
        button,
        160,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('feedback-form-scroll-view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      final buttonCenter = tester.getCenter(button);
      final gesture = await tester.startGesture(buttonCenter);
      await gesture.up();
      await gesture.down(buttonCenter);
      await gesture.up();
      await tester.pump();

      expect(find.text('Analysing your feedback...'), findsOneWidget);
      expect(
        find.text('The local AI model may take some time to respond.'),
        findsOneWidget,
      );
      expect(transport.requestCount, 1);
      expect(store.entries, isEmpty);

      response.complete(modelResponse());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('Feedback classified'), findsOneWidget);
      expect(transport.requestCount, 1);
    });

    testWidgets('handles completion after navigating away safely', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: 'test-token');
      final response = Completer<ApiResponse>();
      final transport = MockApiTransport((_, _, _) => response.future);
      final store = InMemoryFeedbackStore();
      await openFeedbackForm(
        tester,
        config: config,
        transport: transport,
        store: store,
      );
      await enterFeedback(tester);
      await submitFeedback(tester);
      await tester.pump();
      expect(transport.requestCount, 1);

      await tester.tap(find.byKey(const ValueKey('navigation-dashboard')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('CampusFeedback AI'), findsOneWidget);

      response.complete(modelResponse());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('CampusFeedback AI'), findsOneWidget);
      expect(config.connectionState, ApiConnectionState.connected);
      expect(store.entries, hasLength(1));
    });

    testWidgets('missing API configuration offers a settings shortcut', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: '');
      final transport = MockApiTransport((_, _, _) async => modelResponse());
      await openFeedbackForm(tester, config: config, transport: transport);
      await enterFeedback(tester);
      await submitFeedback(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Add an API token in Settings before connecting.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('open-settings-button')),
        findsOneWidget,
      );
      expect(transport.requestCount, 0);
      await tester.tap(find.byKey(const ValueKey('open-settings-button')));
      await tester.pumpAndSettle();
      expect(find.text('API Settings'), findsOneWidget);
    });

    testWidgets('authentication failure preserves form data and can retry', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: 'test-token');
      final transport = MockApiTransport(
        (_, _, _) async => modelResponse(statusCode: 401),
      );
      final store = InMemoryFeedbackStore();
      await openFeedbackForm(
        tester,
        config: config,
        transport: transport,
        store: store,
      );
      await enterFeedback(tester);
      await submitFeedback(tester);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Authentication failed. Check the API token and its permissions.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('open-settings-button')),
        findsOneWidget,
      );
      expect(store.entries, isEmpty);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('student-name-field')),
            )
            .controller!
            .text,
        '  Jamie Student  ',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('faculty-field')))
            .controller!
            .text,
        '  Science  ',
      );

      transport.handler = (_, _, _) async => modelResponse();
      await submitFeedback(tester);
      await tester.pumpAndSettle();

      expect(find.text('Feedback classified'), findsOneWidget);
      expect(store.entries, hasLength(1));
    });

    testWidgets('network failure shows a friendly retryable error', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: 'test-token');
      final transport = MockApiTransport(
        (_, _, _) async => throw const SocketException('private socket detail'),
      );
      await openFeedbackForm(tester, config: config, transport: transport);
      await enterFeedback(tester);
      await submitFeedback(tester);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Could not reach the AI service. Check the server URL and network.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('analyse-feedback-button')),
        findsOneWidget,
      );
      expect(find.textContaining('private socket detail'), findsNothing);
    });

    testWidgets('request timeout produces a retryable timeout message', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(
        apiToken: 'test-token',
        requestTimeout: const Duration(seconds: 1),
      );
      final response = Completer<ApiResponse>();
      final transport = MockApiTransport((_, _, _) => response.future);
      await openFeedbackForm(tester, config: config, transport: transport);
      await enterFeedback(tester);
      await submitFeedback(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(
        find.text('The AI service took too long to respond. Please try again.'),
        findsOneWidget,
      );
      response.complete(modelResponse());
    });

    testWidgets('invalid AI JSON does not create an entry', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: 'test-token');
      final transport = MockApiTransport(
        (_, _, _) async => modelResponse(content: 'not JSON'),
      );
      final store = InMemoryFeedbackStore();
      await openFeedbackForm(
        tester,
        config: config,
        transport: transport,
        store: store,
      );
      await enterFeedback(tester);
      await submitFeedback(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('The AI response was not valid JSON. Please try again.'),
        findsOneWidget,
      );
      expect(store.entries, isEmpty);
    });

    testWidgets('navigates from home through results to another submission', (
      WidgetTester tester,
    ) async {
      final config = ApiConfig(apiToken: 'test-token');
      final transport = MockApiTransport((_, _, _) async => modelResponse());
      await tester.pumpWidget(
        CampusFeedbackApp(
          apiConfig: config,
          classifierService: ClassifierService(
            apiConfig: config,
            transport: transport,
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('home-submit-feedback-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Submit feedback'), findsOneWidget);
      await enterFeedback(tester);
      await submitFeedback(tester);
      await tester.pumpAndSettle();
      expect(find.text('Classification result'), findsOneWidget);

      final submitAnother = find.byKey(const ValueKey('submit-another-button'));
      await tester.scrollUntilVisible(
        submitAnother,
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('result-scroll-view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(submitAnother);
      await tester.pumpAndSettle();
      expect(find.text('Submit feedback'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('navigation-dashboard')));
      await tester.pumpAndSettle();
      expect(find.text('CampusFeedback AI'), findsOneWidget);
    });
  });
}
