import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../models/feedback_entry.dart';

abstract interface class FeedbackStore implements Listenable {
  List<FeedbackEntry> get entries;
  bool get isLoading;
  bool get canManageRecords;
  String? get storageError;

  Future<void> load();
  Future<void> retryStorage();
  Future<void> add(FeedbackEntry entry);
  Future<void> delete(String submissionId);
  Future<void> clear();
}

class InMemoryFeedbackStore extends ChangeNotifier implements FeedbackStore {
  final List<FeedbackEntry> _entries = [];

  @override
  List<FeedbackEntry> get entries => List.unmodifiable(_entries);

  @override
  bool get isLoading => false;

  @override
  bool get canManageRecords => true;

  @override
  String? get storageError => null;

  @override
  Future<void> load() async {}

  @override
  Future<void> retryStorage() async {}

  @override
  Future<void> add(FeedbackEntry entry) async {
    _ensureUnique(entry);
    _entries.add(entry);
    notifyListeners();
  }

  @override
  Future<void> delete(String submissionId) async {
    final previousLength = _entries.length;
    _entries.removeWhere((entry) {
      return entry.submissionId == submissionId;
    });
    if (_entries.length != previousLength) {
      notifyListeners();
    }
  }

  @override
  Future<void> clear() async {
    if (_entries.isEmpty) {
      return;
    }
    _entries.clear();
    notifyListeners();
  }

  void _ensureUnique(FeedbackEntry entry) {
    if (_entries.any(
      (existing) => existing.submissionId == entry.submissionId,
    )) {
      throw StateError(
        'A feedback entry with this submission ID already exists.',
      );
    }
  }
}

typedef DocumentsDirectoryProvider = Future<Directory> Function();

class PersistentFeedbackStore extends ChangeNotifier implements FeedbackStore {
  PersistentFeedbackStore({DocumentsDirectoryProvider? directoryProvider})
    : _directoryProvider =
          directoryProvider ?? getApplicationDocumentsDirectory;

  static const String _fileName = 'campus_feedback_entries.json';

  final DocumentsDirectoryProvider _directoryProvider;
  final List<FeedbackEntry> _entries = [];
  Future<void> _writeQueue = Future<void>.value();
  Future<void>? _loadOperation;
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _storageError;

  @override
  List<FeedbackEntry> get entries => List.unmodifiable(_entries);

  @override
  bool get isLoading => _isLoading;

  @override
  bool get canManageRecords => _hasLoaded;

  @override
  String? get storageError => _storageError;

  @override
  Future<void> load() {
    if (_isLoading) {
      return _loadOperation!;
    }
    if (_hasLoaded) {
      return Future<void>.value();
    }

    _isLoading = true;
    notifyListeners();
    final operation = _loadFromDisk();
    _loadOperation = operation;
    return operation;
  }

  Future<void> _loadFromDisk() async {
    try {
      final file = await _storageFile();
      var diskEntries = <FeedbackEntry>[];
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is! List) {
          throw const FormatException('Saved feedback must be a list.');
        }
        final ids = <String>{};
        for (final value in decoded) {
          if (value is! Map<String, dynamic>) {
            throw const FormatException('Saved feedback entry is invalid.');
          }
          final entry = FeedbackEntry.fromJson(value);
          if (!ids.add(entry.submissionId)) {
            throw const FormatException('Saved feedback IDs are duplicated.');
          }
          diskEntries.add(entry);
        }
      }

      final diskIds = diskEntries.map((entry) => entry.submissionId).toSet();
      final unsavedEntries = _entries
          .where((entry) => !diskIds.contains(entry.submissionId))
          .toList();
      diskEntries.addAll(unsavedEntries);
      _entries
        ..clear()
        ..addAll(diskEntries);
      _hasLoaded = true;
      _storageError = null;
      if (unsavedEntries.isNotEmpty) {
        await _persist();
      }
    } on FileSystemException {
      _storageError =
          'Saved feedback could not be read. In-memory entries were kept. '
          'Retry storage to try again.';
    } on MissingPlatformDirectoryException {
      _storageError = 'The app storage location is unavailable. In-memory entries were kept.';
    } on UnsupportedError {
      _storageError = 'Local feedback storage is not supported on this device.';
    } on FormatException {
      _storageError =
          'Saved feedback data is invalid or corrupted. In-memory entries '
          'were kept.';
    } finally {
      _isLoading = false;
      _loadOperation = null;
      notifyListeners();
    }
  }

  @override
  Future<void> retryStorage() async {
    if (_isLoading) {
      await _loadOperation;
      return;
    }
    if (_hasLoaded) {
      await _persist();
    } else {
      await load();
    }
  }

  @override
  Future<void> add(FeedbackEntry entry) async {
    await _ensureLoaded();
    _ensureUnique(entry);
    _entries.add(entry);
    notifyListeners();
    await _persist();
  }

  @override
  Future<void> delete(String submissionId) async {
    await _ensureLoaded();
    if (!_hasLoaded) {
      return;
    }
    final previousLength = _entries.length;
    _entries.removeWhere((entry) {
      return entry.submissionId == submissionId;
    });
    if (_entries.length != previousLength) {
      notifyListeners();
      await _persist();
    }
  }

  @override
  Future<void> clear() async {
    await _ensureLoaded();
    if (!_hasLoaded || _entries.isEmpty) {
      return;
    }
    _entries.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> _ensureLoaded() async {
    if (_isLoading) {
      await _loadOperation;
    } else if (!_hasLoaded) {
      await load();
    }
  }

  Future<File> _storageFile() async {
    final directory = await _directoryProvider();
    return File('${directory.path}${Platform.pathSeparator}$_fileName');
  }

  Future<void> _persist() {
    final operation = _writeQueue.then((_) async {
      if (!_hasLoaded) {
        _storageError =
            'Saved feedback could not be read. Changes are only in memory.';
        notifyListeners();
        return;
      }
      try {
        final file = await _storageFile();
        await file.parent.create(recursive: true);
        final json = jsonEncode(
          _entries.map((entry) => entry.toJson()).toList(),
        );
        final temporaryFile = File('${file.path}.tmp');
        try {
          await temporaryFile.writeAsString(json, flush: true);
          await temporaryFile.rename(file.path);
        } finally {
          if (await temporaryFile.exists()) {
            await temporaryFile.delete();
          }
        }
        _storageError = null;
      } on FileSystemException {
        _storageError = 'Feedback changes are in memory but could not be saved to this device.';
      } on MissingPlatformDirectoryException {
        _storageError = 'Feedback changes are in memory but the app storage location is unavailable.';
      } on UnsupportedError {
        _storageError =
            'Local feedback storage is not supported on this device.';
      } finally {
        notifyListeners();
      }
    });
    _writeQueue = operation;
    return operation;
  }

  void _ensureUnique(FeedbackEntry entry) {
    if (_entries.any(
      (existing) => existing.submissionId == entry.submissionId,
    )) {
      throw StateError(
        'A feedback entry with this submission ID already exists.',
      );
    }
  }
}
