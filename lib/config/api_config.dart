import 'package:flutter/foundation.dart';

enum ApiConnectionState {
  notConfigured,
  configuredNotVerified,
  connected,
  failed,
}

class ApiConfig extends ChangeNotifier {
  ApiConfig({
    String serverUrl = defaultServerUrl,
    String model = defaultModel,
    String apiToken = '',
    Duration requestTimeout = defaultRequestTimeout,
  }) : this._(serverUrl, model, apiToken, requestTimeout);

  ApiConfig._(
    this._serverUrl,
    this._model,
    this._apiToken,
    this.requestTimeout,
  );

  static const String defaultServerUrl =
      'https://desktop-01edeja.tail62bdc8.ts.net';
  static const String defaultModel = 'qwen2.5:1.5b';
  static const String apiEndpoint = '/api/chat/completions';
  static const Duration defaultRequestTimeout = Duration(seconds: 180);

  String _serverUrl;
  String _model;
  String _apiToken;
  bool _isConnectionVerified = false;
  bool _connectionFailed = false;

  String get serverUrl => _serverUrl;
  set serverUrl(String value) {
    if (_serverUrl != value) {
      _serverUrl = value;
      _resetVerification();
    }
  }

  String get model => _model;
  set model(String value) {
    if (_model != value) {
      _model = value;
      _resetVerification();
    }
  }

  String get apiToken => _apiToken;
  set apiToken(String value) {
    if (_apiToken != value) {
      _apiToken = value;
      _resetVerification();
    }
  }

  final Duration requestTimeout;

  bool get isConfigured {
    final uri = Uri.tryParse(_serverUrl.trim());
    return _model.trim().isNotEmpty &&
        _apiToken.trim().isNotEmpty &&
        uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty;
  }

  ApiConnectionState get connectionState {
    if (!isConfigured) {
      return ApiConnectionState.notConfigured;
    }
    if (_connectionFailed) {
      return ApiConnectionState.failed;
    }
    if (_isConnectionVerified) {
      return ApiConnectionState.connected;
    }
    return ApiConnectionState.configuredNotVerified;
  }

  void updateConfiguration({
    required String serverUrl,
    required String model,
    required String apiToken,
  }) {
    if (_serverUrl == serverUrl && _model == model && _apiToken == apiToken) {
      return;
    }
    _serverUrl = serverUrl;
    _model = model;
    _apiToken = apiToken;
    _resetVerification();
  }

  void markConnectionVerified() {
    if (!isConfigured || (_isConnectionVerified && !_connectionFailed)) {
      return;
    }
    _isConnectionVerified = true;
    _connectionFailed = false;
    notifyListeners();
  }

  void markConnectionFailed() {
    if (!isConfigured || (_connectionFailed && !_isConnectionVerified)) {
      return;
    }
    _isConnectionVerified = false;
    _connectionFailed = true;
    notifyListeners();
  }

  void _resetVerification() {
    _isConnectionVerified = false;
    _connectionFailed = false;
    notifyListeners();
  }
}
