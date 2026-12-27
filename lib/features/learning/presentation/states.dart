import 'package:flutter/material.dart';

import 'common.dart';

class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: context.t.loadingView,
      liveRegion: true,
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            for (final width in [0.45, 1.0, 0.8])
              FractionallySizedBox(
                widthFactor: width,
                child: Container(
                  height: 16,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;
  final VoidCallback? retry;
  const EmptyState(
    this.message, {
    super.key,
    this.icon = Icons.search_off_rounded,
    this.retry,
  });
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      spacing: 12,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 40),
        Text(message, textAlign: TextAlign.center),
        if (retry != null)
          OutlinedButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: Text(context.t.retry),
          ),
      ],
    ),
  );
}
