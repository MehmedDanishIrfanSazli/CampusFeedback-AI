import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../services/classifier_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.apiConfig,
    this.classifierService,
    this.bottomNavigationBar,
    super.key,
  });

  final ApiConfig apiConfig;
  final ClassifierService? classifierService;
  final Widget? bottomNavigationBar;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _serverUrlController;
  late final TextEditingController _modelController;
  late final TextEditingController _tokenController;
  late final ClassifierService _classifierService;
  bool _isTokenVisible = false;
  bool _isTestingConnection = false;
  String? _feedbackMessage;
  bool _feedbackIsSuccess = false;

  @override
  void initState() {
    super.initState();
    _serverUrlController = TextEditingController(
      text: widget.apiConfig.serverUrl,
    );
    _modelController = TextEditingController(text: widget.apiConfig.model);
    _tokenController = TextEditingController(text: widget.apiConfig.apiToken);
    _classifierService =
        widget.classifierService ??
        ClassifierService(apiConfig: widget.apiConfig);
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    _modelController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('API Settings')),
      bottomNavigationBar: widget.bottomNavigationBar,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            primary: false,
            key: const ValueKey('settings-scroll-view'),
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Connect to the classification service',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'These settings are kept in memory for this app session. '
                'Your API token is not saved to device storage.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _serverUrlController,
                decoration: const InputDecoration(
                  labelText: 'Server URL',
                  hintText: 'https://example.com',
                ),
                keyboardType: TextInputType.url,
                validator: _validateServerUrl,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _modelController,
                decoration: const InputDecoration(
                  labelText: 'Model identifier',
                  hintText: 'qwen2.5:1.5b',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a model identifier.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _tokenController,
                decoration: InputDecoration(
                  labelText: 'Bearer API token',
                  hintText: 'Enter your API token',
                  suffixIcon: IconButton(
                    tooltip: _isTokenVisible ? 'Hide token' : 'Show token',
                    icon: Icon(
                      _isTokenVisible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () {
                      setState(() => _isTokenVisible = !_isTokenVisible);
                    },
                  ),
                ),
                obscureText: !_isTokenVisible,
                autocorrect: false,
                enableSuggestions: false,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _isTestingConnection ? null : _saveConfiguration,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save configuration'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _isTestingConnection ? null : _testConnection,
                icon: _isTestingConnection
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.wifi_tethering_rounded),
                label: Text(
                  _isTestingConnection
                      ? 'Testing connection...'
                      : 'Test connection',
                ),
              ),
              if (_feedbackMessage != null) ...[
                const SizedBox(height: 20),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _feedbackIsSuccess
                            ? Icons.check_circle_outline
                            : Icons.error_outline,
                        color: _feedbackIsSuccess
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_feedbackMessage!)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String? _validateServerUrl(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter a server URL.';
    }
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Enter a valid HTTPS URL.';
    }
    return null;
  }

  void _saveConfiguration() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    _applyConfiguration();
    setState(() {
      _feedbackMessage = 'Configuration saved for this session.';
      _feedbackIsSuccess = true;
    });
  }

  Future<void> _testConnection() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    _applyConfiguration();
    setState(() {
      _isTestingConnection = true;
      _feedbackMessage = null;
    });

    try {
      await _classifierService.testConnection();
      if (!mounted) {
        return;
      }
      setState(() {
        _feedbackMessage = 'Connection successful.';
        _feedbackIsSuccess = true;
      });
    } on ClassifierException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _feedbackMessage = error.userMessage;
        _feedbackIsSuccess = false;
      });
    } finally {
      if (mounted) {
        setState(() => _isTestingConnection = false);
      }
    }
  }

  void _applyConfiguration() {
    widget.apiConfig.updateConfiguration(
      serverUrl: _serverUrlController.text.trim(),
      model: _modelController.text.trim(),
      apiToken: _tokenController.text.trim(),
    );
  }
}
