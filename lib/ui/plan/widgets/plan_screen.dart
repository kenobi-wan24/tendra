import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:tendra/ui/core/ui/empty_state.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';

/// Plan tab (Figma: "Your plan").
///
/// Foundation version: header and empty state. The next-exam banner,
/// "Build your week" tiles (Schedule, Availability, Exams, Topics), and
/// today's sessions are added on Days 3–7.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormat('MMMM y').format(DateTime.now());

    return SafeArea(
      bottom: false,
      child: ListView(
        children: [
          ScreenHeader(eyebrow: monthLabel, title: 'Your plan'),
          const EmptyState(
            icon: Icons.event_note_outlined,
            title: 'No study plan yet',
            message:
                'Tendra needs an exam, its topics, and your available study '
                'time before it can shape a realistic plan.',
          ),
        ],
      ),
    );
  }
}
