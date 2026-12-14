import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_feedback_ai/config/api_config.dart';
import 'package:campus_feedback_ai/services/classifier_service.dart';

typedef PostHandler = Future<ApiResponse> Function(
  Uri uri,
  Map<String, String> headers,
  String body,
);

class FakeApiTransport implements ApiTransport {
  FakeApiTransport(this.handler);

  final PostHandler handler;
  Uri? requestedUri;
  Map<String, String>? requestedHeaders;
  String? requestedBody;

  @override
  Future<ApiResponse> post(
    Uri uri, {
    required Map<String, String> headers,
    required String body,
    required Duration timeout,
  }) {
    requestedUri = uri;
    requestedHeaders = headers;
    requestedBody = body;
    return handler(uri, headers, body);
  }
}

ApiConfig testConfig({Duration timeout = const Duration(seconds: 1)}) {
  return ApiConfig(
    serverUrl: 'https://test.example',
    model: 'test-model',
    apiToken: 'test-token',
    requestTimeout: timeout,
  );
}

ApiResponse completionResponse(String content, {int statusCode = 200}) {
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

void main() {
  group('ClassifierService', () {
    test(
      'sends an independent request and parses a successful response',
      () async {
        final transport = FakeApiTransport(
          (_, _, _) async => completionResponse(
            '{"category":"food","sentiment":"negative",'
            '"confidence_percent":95}',
          ),
        );
        final service = ClassifierService(
          apiConfig: testConfig(),
          transport: transport,
        );

        final result = await service.classify(
          faculty: 'Engineering',
          comment: 'The cafeteria food is cold.',
        );

        expect(result.category?.apiValue, 'food');
        expect(result.sentiment.apiValue, 'negative');
        expect(result.confidencePercent, 95);
        expect(transport.requestedUri?.path, ApiConfig.apiEndpoint);
        expect(
          transport.requestedHeaders?[HttpHeaders.authorizationHeader],
          'Bearer test-token',
        );
        expect(
          transport.requestedHeaders?[HttpHeaders.contentTypeHeader],
          'application/json',
        );

        final requestBody =
            jsonDecode(transport.requestedBody!) as Map<String, dynamic>;
        expect(requestBody['model'], 'test-model');
        expect(requestBody['stream'], isFalse);
        expect(requestBody['temperature'], 0.1);
        expect(requestBody['max_tokens'], 150);
        expect(requestBody['response_format'], {'type': 'json_object'});
        final messages = requestBody['messages'] as List<dynamic>;
        expect(messages, hasLength(2));
        final userContent = jsonDecode(messages[1]['content'] as String);
        expect(userContent, {
          'faculty': 'Engineering',
          'comment': 'The cafeteria food is cold.',
        });
        expect(transport.requestedBody, isNot(contains('student_number')));
        expect(transport.requestedBody, isNot(contains('student_name')));
      },
    );

    test(
      'accepts a neutral co-curricular result in a JSON code fence',
      () async {
        final service = ClassifierService(
          apiConfig: testConfig(),
          transport: FakeApiTransport(
            (_, _, _) async => completionResponse('''
```json
{"category":"Co-Curricular","sentiment":"Neutral","confidence_percent":95}
```
'''),
          ),
        );

        final result = await service.classify(
          faculty: 'Computer Science',
          comment: 'A co-curricular briefing is scheduled for Wednesday.',
        );

        expect(result.category?.apiValue, 'co_curricular');
        expect(result.sentiment.apiValue, 'neutral');
        expect(result.confidencePercent, 95);
      },
    );

    test(
      'debug diagnostics do not log submitted or unrecognized values',
      () async {
        final logs = <String>[];
        final originalDebugPrint = debugPrint;
        debugPrint = (message, {wrapWidth}) {
          if (message != null) {
            logs.add(message);
          }
        };
        try {
          final service = ClassifierService(
            apiConfig: testConfig(),
            transport: FakeApiTransport(
              (_, _, _) async => completionResponse(
                '{"category":"private comment",'
                '"sentiment":"private faculty",'
                '"confidence_percent":101}',
              ),
            ),
          );

          await expectLater(
            service.classify(
              faculty: 'private faculty',
              comment: 'private comment',
            ),
            throwsA(
              isA<ClassifierException>().having(
                (error) => error.kind,
                'kind',
                ClassifierErrorKind.invalidClassification,
              ),
            ),
          );
        } finally {
          debugPrint = originalDebugPrint;
        }

        final diagnosticOutput = logs.join('\n');
        expect(diagnosticOutput, contains('unsupported-string'));
        expect(diagnosticOutput, contains('out-of-range'));
        expect(diagnosticOutput, isNot(contains('private comment')));
        expect(diagnosticOutput, isNot(contains('private faculty')));
        expect(diagnosticOutput, isNot(contains('test-token')));
      },
    );

    test('rejects missing API tokens before sending a request', () async {
      final transport = FakeApiTransport(
        (_, _, _) async => completionResponse(''),
      );
      final config = testConfig()..apiToken = ' ';
      final service = ClassifierService(
        apiConfig: config,
        transport: transport,
      );

      await expectLater(
        service.testConnection(),
        throwsA(
          isA<ClassifierException>().having(
            (error) => error.kind,
            'kind',
            ClassifierErrorKind.missingApiToken,
          ),
        ),
      );
      expect(transport.requestedUri, isNull);
    });

    test('rejects insecure HTTP URLs before sending a Bearer token', () async {
      final transport = FakeApiTransport(
        (_, _, _) async => completionResponse('OK'),
      );
      final config = ApiConfig(
        serverUrl: 'http://test.example',
        model: 'test-model',
        apiToken: 'test-token',
      );
      final service = ClassifierService(
        apiConfig: config,
        transport: transport,
      );

      expect(config.isConfigured, isFalse);
      await expectLater(
        service.testConnection(),
        throwsA(
          isA<ClassifierException>().having(
            (error) => error.kind,
            'kind',
            ClassifierErrorKind.invalidConfiguration,
          ),
        ),
      );
      expect(transport.requestedUri, isNull);
    });

    for (final statusCode in [401, 403]) {
      test('maps HTTP $statusCode to an authentication failure', () async {
        final service = ClassifierService(
          apiConfig: testConfig(),
          transport: FakeApiTransport(
            (_, _, _) async => completionResponse('', statusCode: statusCode),
          ),
        );

        await expectLater(
          service.testConnection(),
          throwsA(
            isA<ClassifierException>().having(
              (error) => error.kind,
              'kind',
              ClassifierErrorKind.authentication,
            ),
          ),
        );
      });
    }

    test('maps network failures to a user-facing network error', () async {
      final service = ClassifierService(
        apiConfig: testConfig(),
        transport: FakeApiTransport(
          (_, _, _) async => throw const SocketException('network detail'),
        ),
      );

      await expectLater(
        service.testConnection(),
        throwsA(
          isA<ClassifierException>().having(
            (error) => error.kind,
            'kind',
            ClassifierErrorKind.network,
          ),
        ),
      );
    });

    test('maps request timeouts to a user-facing timeout error', () async {
      final service = ClassifierService(
        apiConfig: testConfig(timeout: const Duration(milliseconds: 10)),
        transport: FakeApiTransport((_, _, _) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return completionResponse('OK');
        }),
      );

      await expectLater(
        service.testConnection(),
        throwsA(
          isA<ClassifierException>().having(
            (error) => error.kind,
            'kind',
            ClassifierErrorKind.timeout,
          ),
        ),
      );
    });

    test('rejects invalid JSON returned in model content', () async {
      final service = ClassifierService(
        apiConfig: testConfig(),
        transport: FakeApiTransport(
          (_, _, _) async => completionResponse('not JSON'),
        ),
      );

      await expectLater(
        service.classify(faculty: 'Engineering', comment: 'Feedback.'),
        throwsA(
          isA<ClassifierException>().having(
            (error) => error.kind,
            'kind',
            ClassifierErrorKind.invalidJson,
          ),
        ),
      );
    });
  });
}
