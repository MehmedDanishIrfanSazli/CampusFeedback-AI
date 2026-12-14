import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../config/categories.dart';
import '../models/feedback_entry.dart';
import '../services/classifier_service.dart';
import '../services/feedback_filter.dart';
import '../services/feedback_store.dart';
import 'feedback_form_screen.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    required this.apiConfig,
    required this.classifierService,
    required this.feedbackStore,
    this.onSelectSubmissionTab,
    this.onReturnHome,
    this.bottomNavigationBar,
    super.key,
  });

  final ApiConfig apiConfig;
  final ClassifierService classifierService;
  final FeedbackStore feedbackStore;
  final VoidCallback? onSelectSubmissionTab;
  final VoidCallback? onReturnHome;
  final Widget? bottomNavigationBar;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  CategoryFilter _categoryFilter = CategoryFilter.all;
  SentimentFilter _sentimentFilter = SentimentFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback history')),
      bottomNavigationBar: widget.bottomNavigationBar,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: widget.feedbackStore,
          builder: (context, _) {
            final entries = widget.feedbackStore.entries;
            final matches = filterFeedbackEntries(
              entries,
              category: _categoryFilter,
              sentiment: _sentimentFilter,
              searchQuery: _searchController.text,
            );
            return Column(
              children: [
                if (widget.feedbackStore.storageError != null)
                  _StorageWarning(
                    message: widget.feedbackStore.storageError!,
                    canManageRecords: widget.feedbackStore.canManageRecords,
                    onRetry: widget.feedbackStore.retryStorage,
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    children: [
                      TextField(
                        key: const ValueKey('history-search-field'),
                        controller: _searchController,
                        decoration: InputDecoration(
                          labelText: 'Search feedback',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.clear),
                                  onPressed: _clearSearch,
                                ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _buildCategoryDropdown()),
                          const SizedBox(width: 12),
                          Expanded(child: _buildSentimentDropdown()),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${matches.length} of ${entries.length} '
                              '${entries.length == 1 ? 'submission' : 'submissions'}',
                              key: const ValueKey('history-match-count'),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          if (entries.isNotEmpty)
                            TextButton.icon(
                              key: const ValueKey('clear-all-feedback-button'),
                              onPressed: widget.feedbackStore.canManageRecords
                                  ? _confirmClearAll
                                  : null,
                              icon: const Icon(Icons.delete_sweep_outlined),
                              label: const Text('Clear all'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(child: _buildContent(context, entries, matches)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Category'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<CategoryFilter>(
          key: const ValueKey('category-filter'),
          value: _categoryFilter,
          isExpanded: true,
          items: CategoryFilter.values.map((filter) {
            return DropdownMenuItem(
              value: filter,
              child: Text(filter.label, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: (filter) {
            if (filter != null) {
              setState(() => _categoryFilter = filter);
            }
          },
        ),
      ),
    );
  }

  Widget _buildSentimentDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Sentiment'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<SentimentFilter>(
          key: const ValueKey('sentiment-filter'),
          value: _sentimentFilter,
          isExpanded: true,
          items: SentimentFilter.values.map((filter) {
            return DropdownMenuItem(
              value: filter,
              child: Text(filter.label, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: (filter) {
            if (filter != null) {
              setState(() => _sentimentFilter = filter);
            }
          },
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<FeedbackEntry> entries,
    List<FeedbackEntry> matches,
  ) {
    if (widget.feedbackStore.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading saved feedback...'),
          ],
        ),
      );
    }

    if (entries.isEmpty) {
      return const _EmptyState(
        icon: Icons.inbox_outlined,
        title: 'No feedback submissions yet',
        message: 'Successfully classified feedback will appear here.',
      );
    }

    if (matches.isEmpty) {
      final hasSearch = _searchController.text.trim().isNotEmpty;
      final hasFilters =
          _categoryFilter != CategoryFilter.all ||
          _sentimentFilter != SentimentFilter.all;
      final title = switch ((hasSearch, hasFilters)) {
        (true, true) => 'No results match your search and filters',
        (true, false) => 'No results match your search',
        (false, true) => 'No results match the selected filters',
        (false, false) => 'No matching submissions',
      };
      return _EmptyState(
        icon: Icons.search_off_outlined,
        title: title,
        message: 'Try adjusting your search or filters.',
        action: TextButton.icon(
          key: const ValueKey('clear-history-filters-button'),
          onPressed: _clearFilters,
          icon: const Icon(Icons.filter_alt_off_outlined),
          label: const Text('Clear Filters'),
        ),
      );
    }

    return ListView.builder(
      primary: false,
      key: const ValueKey('history-entry-list'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: matches.length,
      itemBuilder: (context, index) {
        final entry = matches[index];
        return _HistoryEntryCard(
          key: ValueKey('history-entry-${entry.submissionId}'),
          entry: entry,
          canDelete: widget.feedbackStore.canManageRecords,
          onTap: () => _openResult(entry),
          onDelete: () => _confirmDelete(entry),
        );
      },
    );
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {});
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _categoryFilter = CategoryFilter.all;
      _sentimentFilter = SentimentFilter.all;
    });
  }

  Future<void> _confirmDelete(FeedbackEntry entry) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete feedback?'),
        content: const Text(
          'This submission will be removed from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete-feedback-button'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await widget.feedbackStore.delete(entry.submissionId);
    }
  }

  Future<void> _confirmClearAll() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all feedback?'),
        content: const Text(
          'All saved feedback submissions will be removed from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-clear-feedback-button'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (shouldClear == true) {
      await widget.feedbackStore.clear();
    }
  }

  void _openResult(FeedbackEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          entry: entry,
          storageWarning: widget.feedbackStore.storageError,
          onSubmitAnother: _openNewSubmission,
          onReturnHome: widget.onReturnHome == null
              ? null
              : () {
                  Navigator.of(context).pop();
                  widget.onReturnHome!();
                },
        ),
      ),
    );
  }

  void _openNewSubmission() {
    if (widget.onSelectSubmissionTab != null) {
      Navigator.of(context).pop();
      widget.onSelectSubmissionTab!();
      return;
    }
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
}

class _HistoryEntryCard extends StatelessWidget {
  const _HistoryEntryCard({
    required this.entry,
    required this.canDelete,
    required this.onTap,
    required this.onDelete,
    super.key,
  });

  final FeedbackEntry entry;
  final bool canDelete;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final localDate = entry.submittedAt.toLocal();
    final localTime = TimeOfDay.fromDateTime(localDate);
    final localizations = MaterialLocalizations.of(context);
    final sentimentColor = switch (entry.classification.sentiment) {
      ClassificationSentiment.positive => Colors.green.shade700,
      ClassificationSentiment.negative => Colors.red.shade700,
      ClassificationSentiment.neutral => Colors.grey.shade700,
    };

    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, top: 14, bottom: 14),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                key: ValueKey('open-history-entry-${entry.submissionId}'),
                onTap: onTap,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.studentName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.faculty,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        entry.comment,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text(
                            entry.classification.categoryDisplayLabel,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            entry.classification.sentiment.displayLabel,
                            style: TextStyle(
                              color: sentimentColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Estimated AI confidence '
                            '${entry.classification.confidencePercent}%',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${localizations.formatMediumDate(localDate)} '
                        '${localizations.formatTimeOfDay(localTime)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              key: ValueKey('delete-entry-${entry.submissionId}'),
              tooltip: 'Delete feedback',
              onPressed: canDelete ? onDelete : null,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageWarning extends StatelessWidget {
  const _StorageWarning({
    required this.message,
    required this.canManageRecords,
    required this.onRetry,
  });

  final String message;
  final bool canManageRecords;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('retry-storage-button'),
              onPressed: onRetry,
              child: Text(canManageRecords ? 'Retry save' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
