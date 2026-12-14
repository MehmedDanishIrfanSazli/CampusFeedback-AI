import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../config/categories.dart';
import '../config/app_theme.dart';
import '../models/feedback_entry.dart';
import '../services/dashboard_statistics.dart';
import '../services/feedback_store.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    required this.apiConfig,
    required this.feedbackStore,
    required this.onSubmitFeedback,
    required this.onViewHistory,
    required this.onOpenSettings,
    required this.onOpenResult,
    this.bottomNavigationBar,
    super.key,
  });

  final ApiConfig apiConfig;
  final FeedbackStore feedbackStore;
  final VoidCallback onSubmitFeedback;
  final VoidCallback onViewHistory;
  final VoidCallback onOpenSettings;
  final ValueChanged<FeedbackEntry> onOpenResult;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.only(left: AppTheme.pagePadding),
          child: Icon(Icons.forum_rounded),
        ),
        title: const Text('CampusFeedback AI'),
      ),
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(
        child: SizedBox.expand(
          child: AnimatedBuilder(
            animation: apiConfig,
            builder: (context, _) {
              return AnimatedBuilder(
                animation: feedbackStore,
                builder: (context, _) {
                  final entries = feedbackStore.entries;
                  final statistics = DashboardStatistics.fromEntries(entries);
                  final recentEntries = recentFeedbackEntries(entries);

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: ListView(
                        primary: false,
                        key: const ValueKey('dashboard-scroll-view'),
                        padding: const EdgeInsets.all(AppTheme.pagePadding),
                        children: [
                          Text(
                            'Campus feedback overview',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'A clear view of what students are saying.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 18),
                          _ConnectionStatusCard(
                            status: apiConfig.connectionState,
                            onTap: onOpenSettings,
                          ),
                          if (feedbackStore.storageError != null) ...[
                            const SizedBox(height: 12),
                            _StorageWarning(
                              message: feedbackStore.storageError!,
                              onRetry: feedbackStore.retryStorage,
                            ),
                          ],
                          if (feedbackStore.isLoading) ...[
                            const SizedBox(height: 28),
                            const _LoadingState(),
                          ] else ...[
                            const SizedBox(height: 20),
                            _StatisticsSection(statistics: statistics),
                            if (entries.isEmpty) ...[
                              const SizedBox(height: 16),
                              _NoFeedbackState(
                                onSubmitFeedback: onSubmitFeedback,
                              ),
                            ] else ...[
                              const SizedBox(height: 20),
                              _SentimentDistribution(statistics: statistics),
                              const SizedBox(height: 16),
                              _CategoryDistribution(statistics: statistics),
                              const SizedBox(height: 24),
                              _RecentFeedbackSection(
                                entries: recentEntries,
                                onViewAll: onViewHistory,
                                onOpenResult: onOpenResult,
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StatisticsSection extends StatelessWidget {
  const _StatisticsSection({required this.statistics});

  final DashboardStatistics statistics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final cardWidth = (constraints.maxWidth - spacing * 2) / 3;
        return Column(
          children: [
            _MetricCard(
              label: 'Total Submissions',
              count: statistics.totalSubmissions,
              icon: Icons.forum_outlined,
              prominent: true,
              key: const ValueKey('dashboard-total-submissions'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final sentiment in ClassificationSentiment.values)
                  SizedBox(
                    width: cardWidth,
                    child: _MetricCard(
                      label: sentiment.displayLabel,
                      count: statistics.countForSentiment(sentiment),
                      icon: _sentimentIcon(sentiment),
                      color: _sentimentColor(sentiment),
                      key: ValueKey('dashboard-${sentiment.name}-count'),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.count,
    required this.icon,
    this.prominent = false,
    this.color,
    super.key,
  });

  final String label;
  final int count;
  final IconData icon;
  final bool prominent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = prominent ? scheme.onPrimary : scheme.onSurface;
    return Card(
      color: prominent ? scheme.primary : Colors.white,
      child: Padding(
        padding: EdgeInsets.all(prominent ? 20 : 14),
        child: prominent
            ? Row(
                children: [
                  Icon(icon, size: 30, color: foreground),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$count',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(color: foreground, fontSize: 32),
                        ),
                        Text(
                          label,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: foreground.withValues(alpha: 0.86),
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(height: 8),
                  Text(
                    '$count',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
      ),
    );
  }
}

class _ConnectionStatusCard extends StatelessWidget {
  const _ConnectionStatusCard({required this.status, required this.onTap});

  final ApiConnectionState status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, icon, color) = switch (status) {
      ApiConnectionState.notConfigured => (
        'Not Configured',
        Icons.cloud_off_outlined,
        scheme.onSurfaceVariant,
      ),
      ApiConnectionState.configuredNotVerified => (
        'Configured but Not Verified',
        Icons.cloud_queue_outlined,
        scheme.primary,
      ),
      ApiConnectionState.connected => (
        'Connected',
        Icons.cloud_done_outlined,
        Colors.green.shade700,
      ),
      ApiConnectionState.failed => (
        'Connection Failed',
        Icons.cloud_off_outlined,
        scheme.error,
      ),
    };

    return Card(
      color: Colors.white,
      child: InkWell(
        key: const ValueKey('dashboard-api-status'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI service',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      label,
                      key: const ValueKey('dashboard-api-status-label'),
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(color: color, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: const ValueKey('dashboard-api-settings-button'),
                onPressed: onTap,
                child: const Text('Settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SentimentDistribution extends StatelessWidget {
  const _SentimentDistribution({required this.statistics});

  final DashboardStatistics statistics;

  @override
  Widget build(BuildContext context) {
    final total = statistics.totalSubmissions;
    final counts = ClassificationSentiment.values
        .map(statistics.countForSentiment)
        .toList();

    return _ChartCard(
      title: 'Sentiment Distribution',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chart = SizedBox(
            width: 132,
            height: 132,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(132),
                  painter: _DonutPainter(counts: counts, total: total),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$total',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text('total', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          );
          final legend = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (
                var index = 0;
                index < ClassificationSentiment.values.length;
                index++
              )
                _SentimentLegendRow(
                  sentiment: ClassificationSentiment.values[index],
                  count: counts[index],
                  total: total,
                ),
            ],
          );

          if (constraints.maxWidth < 360) {
            return Column(
              children: [chart, const SizedBox(height: 12), legend],
            );
          }

          return Row(
            children: [
              chart,
              const SizedBox(width: 12),
              Expanded(child: legend),
            ],
          );
        },
      ),
    );
  }
}

class _SentimentLegendRow extends StatelessWidget {
  const _SentimentLegendRow({
    required this.sentiment,
    required this.count,
    required this.total,
  });

  final ClassificationSentiment sentiment;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final percentage = total == 0 ? 0 : (count * 100 / total).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(Icons.circle, size: 10, color: _sentimentColor(sentiment)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              sentiment.displayLabel,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Text(
            '$count ($percentage%)',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.counts, required this.total});

  final List<int> counts;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius - 14);
    const strokeWidth = 22.0;
    final trackPaint = Paint()
      ..color = Colors.blueGrey.shade50
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius - 14, trackPaint);

    if (total <= 0) {
      return;
    }

    var startAngle = -math.pi / 2;
    for (var index = 0; index < counts.length; index++) {
      final count = counts[index];
      if (count == 0) {
        continue;
      }
      final sweepAngle = math.pi * 2 * count / total;
      final paint = Paint()
        ..color = _sentimentColor(ClassificationSentiment.values[index])
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.total != total ||
        !listEquals(oldDelegate.counts, counts);
  }
}

class _CategoryDistribution extends StatelessWidget {
  const _CategoryDistribution({required this.statistics});

  final DashboardStatistics statistics;

  @override
  Widget build(BuildContext context) {
    final categories = <ClassificationCategory?>[
      ...ClassificationCategory.values,
      null,
    ];
    final maxCount = categories
        .map(statistics.countForCategory)
        .fold<int>(0, math.max);

    return _ChartCard(
      title: 'Feedback by Category',
      child: Column(
        children: [
          for (final category in categories)
            _CategoryBar(
              label: category?.displayLabel ?? 'Uncategorised',
              count: statistics.countForCategory(category),
              maximum: maxCount,
            ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.label,
    required this.count,
    required this.maximum,
  });

  final String label;
  final int count;
  final int maximum;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final labelWidth = constraints.maxWidth < 380 ? 126.0 : 168.0;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              SizedBox(
                width: labelWidth,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: maximum == 0 ? 0 : count / maximum,
                    minHeight: 8,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  ),
                ),
              ),
              SizedBox(
                width: 34,
                child: Text(
                  '$count',
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RecentFeedbackSection extends StatelessWidget {
  const _RecentFeedbackSection({
    required this.entries,
    required this.onViewAll,
    required this.onOpenResult,
  });

  final List<FeedbackEntry> entries;
  final VoidCallback onViewAll;
  final ValueChanged<FeedbackEntry> onOpenResult;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Recent Feedback',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              key: const ValueKey('dashboard-view-all-button'),
              onPressed: onViewAll,
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final entry in entries)
          _RecentFeedbackCard(entry: entry, onTap: () => onOpenResult(entry)),
      ],
    );
  }
}

class _RecentFeedbackCard extends StatelessWidget {
  const _RecentFeedbackCard({required this.entry, required this.onTap});

  final FeedbackEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final localDate = entry.submittedAt.toLocal();
    return Card(
      color: Colors.white,
      child: InkWell(
        key: ValueKey('dashboard-recent-${entry.submissionId}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.studentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    MaterialLocalizations.of(context)
                        .formatMediumDate(localDate),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 6),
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
                      color: _sentimentColor(entry.classification.sentiment),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoFeedbackState extends StatelessWidget {
  const _NoFeedbackState({required this.onSubmitFeedback});

  final VoidCallback onSubmitFeedback;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(
              Icons.forum_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'No feedback submissions yet',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Submit feedback to see campus insights and recent results here.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              key: const ValueKey('dashboard-empty-submit-button'),
              onPressed: onSubmitFeedback,
              icon: const Icon(Icons.add_comment_outlined),
              label: const Text('Submit Feedback'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 14),
          Text('Loading saved feedback...'),
        ],
      ),
    );
  }
}

class _StorageWarning extends StatelessWidget {
  const _StorageWarning({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(12),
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
              key: const ValueKey('dashboard-retry-storage-button'),
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

Color _sentimentColor(ClassificationSentiment sentiment) {
  return switch (sentiment) {
    ClassificationSentiment.positive => Colors.green.shade700,
    ClassificationSentiment.negative => Colors.red.shade700,
    ClassificationSentiment.neutral => Colors.grey.shade700,
  };
}

IconData _sentimentIcon(ClassificationSentiment sentiment) {
  return switch (sentiment) {
    ClassificationSentiment.positive => Icons.sentiment_satisfied_alt_outlined,
    ClassificationSentiment.negative => Icons.sentiment_dissatisfied_outlined,
    ClassificationSentiment.neutral => Icons.sentiment_neutral_outlined,
  };
}
