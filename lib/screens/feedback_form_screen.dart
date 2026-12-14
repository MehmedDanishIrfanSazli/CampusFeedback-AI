import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../models/feedback_entry.dart';
import '../services/classifier_service.dart';
import '../services/feedback_store.dart';
import 'result_screen.dart';
import 'settings_screen.dart';

class FeedbackFormScreen extends StatefulWidget {
  const FeedbackFormScreen({
    required this.apiConfig,
    required this.classifierService,
    required this.feedbackStore,
    this.onOpenSettings,
    this.onSelectSubmissionTab,
    this.onReturnHome,
    this.isActive,
    this.bottomNavigationBar,
    super.key,
  });

  final ApiConfig apiConfig;
  final ClassifierService classifierService;
  final FeedbackStore feedbackStore;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onSelectSubmissionTab;
  final VoidCallback? onReturnHome;
  final bool Function()? isActive;
  final Widget? bottomNavigationBar;

  @override
  State<FeedbackFormScreen> createState() => _FeedbackFormScreenState();
}

class _FeedbackFormScreenState extends State<FeedbackFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _studentNameController = TextEditingController();
  final _studentNumberController = TextEditingController();
  final _facultyController = TextEditingController();
  final _commentController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;
  bool _showSettingsShortcut = false;

  @override
  void dispose() {
    _studentNameController.dispose();
    _studentNumberController.dispose();
    _facultyController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submit feedback')),
      bottomNavigationBar: widget.bottomNavigationBar,
      body: SafeArea(
        child: SizedBox.expand(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Form(
                key: _formKey,
                child: ListView(
                  primary: false,
                  key: const ValueKey('feedback-form-scroll-view'),
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text(
                      'Tell us what happened',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your name and student number stay in this app and are '
                      'not sent to the AI service.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      key: const ValueKey('student-name-field'),
                      controller: _studentNameController,
                      enabled: !_isSubmitting,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Student name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: _requiredValidator('Enter your name.'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('student-number-field'),
                      controller: _studentNumberController,
                      enabled: !_isSubmitting,
                      decoration: const InputDecoration(
                        labelText: 'Student number (optional)',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('faculty-field'),
                      controller: _facultyController,
                      enabled: !_isSubmitting,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Faculty',
                        prefixIcon: Icon(Icons.account_balance_outlined),
                      ),
                      validator: _requiredValidator('Enter your faculty.'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('comment-field'),
                      controller: _commentController,
                      enabled: !_isSubmitting,
                      minLines: 4,
                      maxLines: 7,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Comment or complaint',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.edit_note_outlined),
                      ),
                      validator: _requiredValidator('Enter your feedback.'),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 20),
                      _buildErrorPanel(context),
                    ],
                    if (_isSubmitting) ...[
                      const SizedBox(height: 24),
                      _buildLoadingPanel(context),
                    ],
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      key: const ValueKey('analyse-feedback-button'),
                      onPressed: _isSubmitting ? null : _submitFeedback,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_awesome_outlined),
                      label: Text(
                        _errorMessage == null
                            ? 'Analyse Feedback'
                            : 'Retry analysis',
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const ValueKey('clear-feedback-button'),
                      onPressed: _isSubmitting ? null : _clearForm,
                      icon: const Icon(Icons.clear_all),
                      label: const Text('Clear Form'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? Function(String?) _requiredValidator(String message) {
    return (value) => value == null || value.trim().isEmpty ? message : null;
  }

  Widget _buildLoadingPanel(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer
            .withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Analysing your feedback...',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 4),
                Text('The local AI model may take some time to respond.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorPanel(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.error_outline,
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _errorMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
          if (_showSettingsShortcut) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              key: const ValueKey('open-settings-button'),
              onPressed: _openSettings,
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Open API settings'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _submitFeedback() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) {
      return;
    }

    final configurationError = _configurationError();
    if (configurationError != null) {
      _showError(configurationError);
      return;
    }

    FocusScope.of(context).unfocus();
    final studentName = _studentNameController.text.trim();
    final studentNumber = _studentNumberController.text.trim();
    final faculty = _facultyController.text.trim();
    final comment = _commentController.text.trim();

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _showSettingsShortcut = false;
    });

    try {
      final classification = await widget.classifierService.classify(
        faculty: faculty,
        comment: comment,
      );
      final entry = FeedbackEntry.create(
        studentName: studentName,
        studentNumber: studentNumber.isEmpty ? null : studentNumber,
        faculty: faculty,
        comment: comment,
        classification: classification,
      );
      await widget.feedbackStore.add(entry);
      if (!mounted || (widget.isActive != null && !widget.isActive!())) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            entry: entry,
            storageWarning: widget.feedbackStore.storageError,
            onSubmitAnother: () {
              if (widget.onSelectSubmissionTab != null) {
                Navigator.of(context).pop();
                _clearForm();
                widget.onSelectSubmissionTab!();
              } else {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(
                    builder: (_) => FeedbackFormScreen(
                      apiConfig: widget.apiConfig,
                      classifierService: widget.classifierService,
                      feedbackStore: widget.feedbackStore,
                    ),
                  ),
                  (route) => route.isFirst,
                );
              }
            },
            onReturnHome: widget.onReturnHome == null
                ? null
                : () {
                    Navigator.of(context).pop();
                    widget.onReturnHome!();
                  },
          ),
        ),
      );
    } on ClassifierException catch (error) {
      if (!mounted) {
        return;
      }
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  ClassifierException? _configurationError() {
    if (widget.apiConfig.apiToken.trim().isEmpty) {
      return const ClassifierException(ClassifierErrorKind.missingApiToken);
    }
    final serverUri = Uri.tryParse(widget.apiConfig.serverUrl.trim());
    if (widget.apiConfig.model.trim().isEmpty ||
        serverUri == null ||
        serverUri.scheme != 'https' ||
        serverUri.host.isEmpty) {
      return const ClassifierException(
        ClassifierErrorKind.invalidConfiguration,
      );
    }
    return null;
  }

  void _showError(ClassifierException error) {
    setState(() {
      _errorMessage = error.userMessage;
      _showSettingsShortcut = switch (error.kind) {
        ClassifierErrorKind.invalidConfiguration ||
        ClassifierErrorKind.missingApiToken ||
        ClassifierErrorKind.authentication => true,
        _ => false,
      };
    });
  }

  void _clearForm() {
    _formKey.currentState?.reset();
    _studentNameController.clear();
    _studentNumberController.clear();
    _facultyController.clear();
    _commentController.clear();
    setState(() {
      _errorMessage = null;
      _showSettingsShortcut = false;
    });
  }

  void _openSettings() {
    if (widget.onOpenSettings != null) {
      widget.onOpenSettings!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          apiConfig: widget.apiConfig,
          classifierService: widget.classifierService,
        ),
      ),
    );
  }
}
