import 'package:material_ui/material_ui.dart';

import '../config/categories.dart';
import '../models/classification_result.dart';

class ResultCard extends StatelessWidget {
  const ResultCard({required this.classification, super.key});

  final ClassificationResult classification;

  @override
  Widget build(BuildContext context) {
    final sentimentColor = switch (classification.sentiment) {
      ClassificationSentiment.positive => Colors.green.shade700,
      ClassificationSentiment.negative => Colors.red.shade700,
      ClassificationSentiment.neutral => Colors.grey.shade700,
    };

    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AI classification',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            Text('Category', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(
              classification.categoryDisplayLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            Text('Sentiment', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: sentimentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 10, color: sentimentColor),
                    const SizedBox(width: 8),
                    Text(
                      classification.sentiment.displayLabel,
                      style: TextStyle(
                        color: sentimentColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Estimated AI confidence',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${classification.confidencePercent}%',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: classification.confidencePercent / 100,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 10),
            Text(
              "This is the model's estimate, not verified classification "
              'accuracy.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
