import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_feedback_ai/config/api_config.dart';
import 'package:campus_feedback_ai/main.dart';

void main() {
  testWidgets('shows the CampusFeedback AI dashboard and navigation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(CampusFeedbackApp(apiConfig: ApiConfig()));

    expect(find.text('CampusFeedback AI'), findsOneWidget);
    expect(find.text('Campus feedback overview'), findsOneWidget);
    expect(find.text('Total Submissions'), findsOneWidget);
    expect(find.text('No feedback submissions yet'), findsOneWidget);
    expect(find.text('Not Configured'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('home-submit-feedback-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('home-feedback-history-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('home-api-settings-button')),
      findsOneWidget,
    );
    expect(find.text('Dashboard'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('main-navigation-bar')),
        matching: find.text('Submit Feedback'),
      ),
      findsOneWidget,
    );
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Settings'), findsWidgets);
  });

  testWidgets('settings mask the token and save changes for this session', (
    WidgetTester tester,
  ) async {
    final apiConfig = ApiConfig();
    await tester.pumpWidget(CampusFeedbackApp(apiConfig: apiConfig));

    final settingsButton = find.byKey(
      const ValueKey('home-api-settings-button'),
    );
    await tester.tap(settingsButton);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    final tokenField = fields.at(2);
    final tokenInput = find.descendant(
      of: tokenField,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(tokenInput).obscureText, isTrue);
    await tester.enterText(fields.at(0), 'https://api.example');
    await tester.enterText(fields.at(1), 'test-model');
    await tester.enterText(fields.at(2), 'session-only-token');
    await tester.tap(find.byTooltip('Show token'));
    await tester.pump();
    expect(tester.widget<EditableText>(tokenInput).obscureText, isFalse);

    final saveButton = find.text('Save configuration');
    await tester.scrollUntilVisible(
      saveButton,
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('settings-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(of: saveButton, matching: find.byType(ElevatedButton)),
    );
    await tester.pumpAndSettle();

    expect(apiConfig.serverUrl, 'https://api.example');
    expect(apiConfig.model, 'test-model');
    expect(apiConfig.apiToken, 'session-only-token');
    expect(find.text('Configuration saved for this session.'), findsOneWidget);
  });
}
