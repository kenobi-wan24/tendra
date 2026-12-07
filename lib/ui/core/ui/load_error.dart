import 'package:flutter/material.dart';

import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// Shown when a list could not be loaded from Firestore, with a retry button.
class LoadError extends StatelessWidget {
  const LoadError({
    super.key,
    required this.title,
    required this.onRetry,
    this.error,
  });

  final String title;
  final VoidCallback onRetry;

  /// The error from the repository. A [DataException] carries a message that
  /// says what went wrong (for example, access refused by the rules).
  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 48, 28, 20),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 38,
            color: TendraColors.muted,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            error is DataException
                ? (error as DataException).message
                : 'Check your connection, then try again.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}
