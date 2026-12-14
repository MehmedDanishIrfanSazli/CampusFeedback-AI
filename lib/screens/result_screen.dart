import 'package:material_ui/material_ui.dart';

import '../models/feedback_entry.dart';
import '../widgets/result_card.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    required this.entry,
    required this.onSubmitAnother,
    this.storageWarning,
    this.onReturnHome,
    super.key,
  });

  final FeedbackEntry entry;
  final VoidCallback onSubmitAnother;
  final String? storageWarning;
  final VoidCallback? onReturnHome;

  @override
  Widget build(BuildContext context) {
    final localDate = entry.submittedAt.toLocal();
    final localTime = TimeOfDay.fromDateTime(localDate);
    final localizations = MaterialLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Classification result')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              primary: false,
              key: const ValueKey('result-scroll-view'),
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Feedback classified',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Submitted ${localizations.formatMediumDate(localDate)} '
                  'at ${localizations.formatTimeOfDay(localTime)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (storageWarning != null) ...[
                  const SizedBox(height: 16),
                  Material(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              storageWarning!,
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DetailLine(label: 'Student', value: entry.studentName),
                        const SizedBox(height: 16),
                        _DetailLine(label: 'Faculty', value: entry.faculty),
                        const SizedBox(height: 16),
                        Text(
                          'Original comment',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          entry.comment,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ResultCard(classification: entry.classification),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  key: const ValueKey('submit-another-button'),
                  onPressed: onSubmitAnother,
                  icon: const Icon(Icons.add_comment_outlined),
                  label: const Text('Submit another comment'),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  key: const ValueKey('return-home-button'),
                  onPressed: () {
                    if (onReturnHome != null) {
                      onReturnHome!();
                    } else {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    }
                  },
                  icon: const Icon(Icons.home_outlined),
                  label: const Text('Return to home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}
