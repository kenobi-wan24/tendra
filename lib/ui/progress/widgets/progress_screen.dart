import 'package:flutter/material.dart';

import 'package:tendra/ui/core/ui/empty_state.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';

/// Progress tab (Figma: "Your progress" with Overview / Study history).
///
/// Foundation version: header and empty state. Study activity, topic
/// completion, preparation progress, and history are added on Day 11.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        children: const [
          ScreenHeader(eyebrow: 'Your growth', title: 'Your progress'),
          EmptyState(
            icon: Icons.insights_outlined,
            title: 'No study activity yet',
            message:
                'Finished focus sessions and the topics you mark complete '
                'will appear here.',
          ),
        ],
      ),
    );
  }
}
