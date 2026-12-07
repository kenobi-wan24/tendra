import 'package:flutter/material.dart';

import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';

/// Asks the student to confirm before a topic is deleted.
/// Returns true only when they tap "Delete".
Future<bool> confirmDeleteTopic(BuildContext context, Topic topic) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: TendraColors.surface,
      title: const Text('Delete this topic?', style: TendraText.title),
      content: Text(
        '“${topic.name}” and its estimated ${topic.estimatedMinutes} minutes '
        'will be removed from this exam. This can\'t be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(backgroundColor: TendraColors.error),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
