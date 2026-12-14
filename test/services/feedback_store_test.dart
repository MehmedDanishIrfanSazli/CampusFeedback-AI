import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:campus_feedback_ai/config/categories.dart';
import 'package:campus_feedback_ai/models/classification_result.dart';
import 'package:campus_feedback_ai/models/feedback_entry.dart';
import 'package:campus_feedback_ai/services/feedback_store.dart';

FeedbackEntry createEntry({
  String id = 'entry-1',
  String comment = 'A sample comment.',
}) {
  return FeedbackEntry(
    submissionId: id,
    studentName: 'Alex Student',
    studentNumber: '100200',
    faculty: 'Engineering',
    comment: comment,
    submittedAt: DateTime.utc(2026, 12, 14, 8, 30),
    classification: const ClassificationResult(
      category: ClassificationCategory.academic,
      sentiment: ClassificationSentiment.positive,
      confidencePercent: 80,
    ),
  );
}

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('campus-feedback-store-');
  });

  tearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  test('persists entries and restores them in a new store', () async {
    final store = PersistentFeedbackStore(
      directoryProvider: () async => directory,
    );
    await store.load();
    await store.add(createEntry());

    final restoredStore = PersistentFeedbackStore(
      directoryProvider: () async => directory,
    );
    await restoredStore.load();

    expect(restoredStore.entries, hasLength(1));
    expect(restoredStore.entries.single.submissionId, 'entry-1');
    expect(
      restoredStore.entries.single.classification.category,
      ClassificationCategory.academic,
    );
    expect(restoredStore.entries.single.comment, 'A sample comment.');
  });

  test('prevents duplicate submission IDs in memory and on disk', () async {
    final store = PersistentFeedbackStore(
      directoryProvider: () async => directory,
    );
    await store.load();
    await store.add(createEntry());

    await expectLater(store.add(createEntry()), throwsStateError);

    final json = await File(
      '${directory.path}${Platform.pathSeparator}'
      'campus_feedback_entries.json',
    ).readAsString();
    expect(jsonDecode(json), hasLength(1));
  });

  test('deletes and clears entries from persistent storage', () async {
    final store = PersistentFeedbackStore(
      directoryProvider: () async => directory,
    );
    await store.load();
    await store.add(createEntry());
    await store.add(createEntry(id: 'entry-2'));
    await store.delete('entry-1');

    final afterDelete = PersistentFeedbackStore(
      directoryProvider: () async => directory,
    );
    await afterDelete.load();
    expect(afterDelete.entries.map((entry) => entry.submissionId), ['entry-2']);

    await afterDelete.clear();
    final afterClear = PersistentFeedbackStore(
      directoryProvider: () async => directory,
    );
    await afterClear.load();
    expect(afterClear.entries, isEmpty);
  });

  test(
    'reports corrupted storage without throwing or replacing the file',
    () async {
      final file = File(
        '${directory.path}${Platform.pathSeparator}'
        'campus_feedback_entries.json',
      );
      await file.writeAsString('{invalid json');
      final store = PersistentFeedbackStore(
        directoryProvider: () async => directory,
      );

      await expectLater(store.load(), completes);

      expect(store.storageError, isNotNull);
      expect(store.canManageRecords, isFalse);
      expect(await file.readAsString(), '{invalid json');
    },
  );

  test('keeps new entries in memory and reports write failures', () async {
    final blockedDirectory = Directory(
      '${directory.path}${Platform.pathSeparator}not-a-directory',
    );
    await File(blockedDirectory.path).writeAsString('file');
    final store = PersistentFeedbackStore(
      directoryProvider: () async => blockedDirectory,
    );
    await store.load();
    await store.add(createEntry());

    expect(store.entries, hasLength(1));
    expect(store.storageError, contains('could not be saved'));
  });

  test('preserves the last saved file when an atomic write fails', () async {
    final store = PersistentFeedbackStore(
      directoryProvider: () async => directory,
    );
    await store.load();
    await store.add(createEntry());

    final file = File(
      '${directory.path}${Platform.pathSeparator}'
      'campus_feedback_entries.json',
    );
    final previousContents = await file.readAsString();
    await Directory('${file.path}.tmp').create();
    await store.add(createEntry(id: 'entry-2'));

    expect(store.entries, hasLength(2));
    expect(store.storageError, contains('could not be saved'));
    expect(await file.readAsString(), previousContents);
  });

  test('exposes loading state during storage initialization', () async {
    final directoryPromise = Completer<Directory>();
    final store = PersistentFeedbackStore(
      directoryProvider: () => directoryPromise.future,
    );

    final loading = store.load();
    expect(store.isLoading, isTrue);
    directoryPromise.complete(directory);
    await loading;

    expect(store.isLoading, isFalse);
    expect(store.storageError, isNull);
  });
}
