import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/date_day.dart';
import 'package:tendra/ui/core/ui/exam_countdown.dart';
import 'package:tendra/ui/core/ui/exam_tree.dart';
import 'package:tendra/ui/core/ui/load_segment.dart';
import 'package:tendra/ui/core/ui/pip_niche.dart';
import 'package:tendra/ui/core/ui/prep_branch.dart';
import 'package:tendra/ui/core/ui/session_row.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_icon.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/core/ui/week_day_row.dart';
import 'package:tendra/ui/shell/widgets/tendra_bottom_nav.dart';

/// Debug-only page that shows every shared component with sample data.
///
/// It exists so the components can be checked on a phone against the Figma
/// board before any real screen uses them. It is never part of a release
/// build: the route is only added in debug mode (see routing/router.dart).
///
/// The sample values are the ones drawn in Figma. They are not real data.
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({super.key});

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  int _navIndex = 0;
  int _selectedDay = 2;
  PipPose _pose = PipPose.greeting;
  String _lastAction = 'Nothing tapped yet.';
  bool _saving = false;

  void _note(String action) => setState(() => _lastAction = action);

  /// Shows the primary button's spinner for two seconds.
  Future<void> _showSaving() async {
    setState(() => _saving = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Component gallery')),
      // The real bottom nav, so its size and safe area can be checked.
      bottomNavigationBar: TendraBottomNav(
        items: const [
          TendraNavItem(label: 'Home', iconAsset: TendraIcons.home),
          TendraNavItem(label: 'Plan', iconAsset: TendraIcons.calendar),
          TendraNavItem(label: 'Progress', iconAsset: TendraIcons.leaf),
          TendraNavItem(label: 'Profile', iconAsset: TendraIcons.user),
        ],
        currentIndex: _navIndex,
        onTabSelected: (index) => setState(() => _navIndex = index),
        onCreate: () => _note('Quick Create tapped.'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(TendraSpace.page),
        children: [
          Text(_lastAction, style: TendraText.caption),

          const _Heading('Type'),
          const Text('64', style: TendraText.numeralXL),
          const Text('44', style: TendraText.numeralL),
          const Text('Headline', style: TendraText.headline),
          const Text('Section', style: TendraText.section),
          const Text('Pip voice, in italics.', style: TendraText.pipVoice),
          const Text('Title S', style: TendraText.titleS),
          const Text('Body text for longer reading.', style: TendraText.body),
          const Text('Body S', style: TendraText.bodyS),
          const Text('Label', style: TendraText.label),
          const Text('Caption, the smallest text', style: TendraText.caption),

          const _Heading('Colours'),
          const Wrap(
            spacing: TendraSpace.s8,
            runSpacing: TendraSpace.s8,
            children: [
              _Swatch('Paper', TendraColors.ivory),
              _Swatch('Surface', TendraColors.surface),
              _Swatch('Mint', TendraColors.mint),
              _Swatch('Forest', TendraColors.forest),
              _Swatch('Sage', TendraColors.sage),
              _Swatch('Sunlight', TendraColors.sunlight),
              _Swatch('Bark', TendraColors.bark),
              _Swatch('Line', TendraColors.line),
              _Swatch('Error', TendraColors.error),
            ],
          ),
          const SizedBox(height: TendraSpace.s12),
          Wrap(
            spacing: TendraSpace.s8,
            runSpacing: TendraSpace.s8,
            children: [
              for (final accent in TendraAccent.values)
                _Swatch('Accent ${accent.label}', accent.color),
            ],
          ),

          const _Heading('Buttons'),
          Wrap(
            spacing: TendraSpace.s12,
            runSpacing: TendraSpace.s12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TendraPrimaryButton(
                label: 'Start session',
                expand: false,
                onPressed: () => _note('Primary tapped.'),
              ),
              TendraSecondaryButton(
                label: 'Start session',
                expand: false,
                onPressed: () => _note('Secondary tapped.'),
              ),
              TendraQuietButton(
                label: 'Not now',
                onPressed: () => _note('Quiet tapped.'),
              ),
            ],
          ),
          const SizedBox(height: TendraSpace.s12),
          const TendraPrimaryButton(label: 'Disabled', onPressed: null),
          const SizedBox(height: TendraSpace.s12),
          TendraPrimaryButton(
            label: 'Tap to see the saving state',
            isLoading: _saving,
            onPressed: _showSaving,
          ),

          const _Heading('Status'),
          for (final status in TendraStatus.values)
            Padding(
              padding: const EdgeInsets.only(bottom: TendraSpace.s8),
              child: Row(
                children: [
                  TendraStatusMark(status),
                  const SizedBox(width: TendraSpace.s16),
                  // Flexible lets long status words wrap at large text.
                  Flexible(child: TendraStatusLabel(status)),
                ],
              ),
            ),

          const _Heading('Session rows'),
          const SessionRow(
            time: '9:00 AM',
            duration: '30 min',
            topic: 'Genetics',
            exam: 'Biology Unit Test',
            status: TendraStatus.done,
            statusText: 'Done, 30 focused minutes',
          ),
          const SessionRow(
            time: '7:00 PM',
            duration: '30 min',
            topic: 'Stoichiometry',
            exam: 'Chemistry Quiz',
            status: TendraStatus.planned,
          ),
          const SessionRow(
            time: '11:00 AM',
            duration: '30 min',
            topic: 'Cell Structure',
            exam: 'Biology Unit Test',
            status: TendraStatus.partlyDone,
            statusText: 'Partly done, 15 of 30 min',
            minutesDone: 15,
            minutesPlanned: 30,
          ),
          const SessionRow(
            time: '2:00 PM',
            duration: '30 min',
            topic: 'Mole Concept',
            exam: 'Chemistry Quiz',
            status: TendraStatus.interrupted,
            statusText: 'Interrupted at 12 of 30 min',
          ),
          const SessionRow(
            time: '7:00 PM',
            duration: '30 min',
            topic: 'Atomic Structure',
            exam: 'Chemistry Quiz',
            status: TendraStatus.moved,
            statusText: 'Moved here from Tue, 4:00 PM',
          ),
          const SessionRow(
            time: '8:00 AM',
            duration: '30 min',
            topic: 'Photosynthesis',
            exam: 'Biology Unit Test',
            status: TendraStatus.needsConfirmation,
          ),
          SessionRow(
            time: '4:00 PM',
            duration: '30 min',
            topic: 'Cell Division',
            exam: 'Biology Unit Test',
            status: TendraStatus.planned,
            isUpNext: true,
            onStart: () => _note('Start session tapped.'),
          ),

          const _Heading('Date ruler'),
          // Seven 48 px cells fit a normal phone. On a narrower phone the
          // ruler scrolls sideways instead of overflowing.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < 7; index++)
                  DateDay(
                    weekday: const [
                      'Mon',
                      'Tue',
                      'Wed',
                      'Thu',
                      'Fri',
                      'Sat',
                      'Sun',
                    ][index],
                    date: '${index + 2}',
                    isToday: index == 2,
                    isSelected: index == _selectedDay,
                    isUnavailable: index == 4,
                    hasStudy: index != 5,
                    onTap: () => setState(() => _selectedDay = index),
                  ),
              ],
            ),
          ),

          const _Heading('Week'),
          const WeekDayRow(
            weekday: 'Mon',
            date: '2',
            availableMinutes: 90,
            segments: [
              LoadSegmentData(minutes: 30, state: LoadState.done),
              LoadSegmentData(minutes: 30, state: LoadState.done),
            ],
            detail: '2 done',
          ),
          const WeekDayRow(
            weekday: 'Wed',
            date: '4',
            isToday: true,
            availableMinutes: 180,
            segments: [
              LoadSegmentData(minutes: 30, state: LoadState.done),
              LoadSegmentData(minutes: 30, state: LoadState.partlyDone),
              LoadSegmentData(minutes: 30, state: LoadState.planned),
              LoadSegmentData(minutes: 30, state: LoadState.moved),
            ],
            detail: '1 done, 1 moved',
          ),
          const WeekDayRow(
            weekday: 'Thu',
            date: '5',
            availableMinutes: 60,
            segments: [
              LoadSegmentData(minutes: 30, state: LoadState.needsConfirmation),
              LoadSegmentData(minutes: 30, state: LoadState.planned),
            ],
            detail: '1 to confirm',
          ),
          const WeekDayRow(weekday: 'Fri', date: '6', availableMinutes: 0),

          const _Heading('Exam countdown'),
          ExamCountdown(
            daysLeft: 8,
            examTitle: 'Biology Unit Test',
            dateLabel: 'Thursday, 12 November',
            topics: const [
              PrepTopic(studiedMinutes: 45, estimatedMinutes: 90),
              PrepTopic(studiedMinutes: 35, estimatedMinutes: 90),
              PrepTopic(studiedMinutes: 10, estimatedMinutes: 90),
            ],
            prepCaption: '33% of planned study time done',
            onTap: () => _note('Exam countdown tapped.'),
          ),

          const _Heading('Exam tree'),
          const Text(
            'Bare branches, then 5 leaves (2 today), then a full tree.',
            style: TendraText.caption,
          ),
          const SizedBox(height: TendraSpace.s8),
          const Wrap(
            spacing: TendraSpace.s8,
            runSpacing: TendraSpace.s8,
            children: [
              ExamTree(topicCount: 3, size: 96),
              ExamTree(topicCount: 4, leaves: 5, leavesToday: 2, size: 96),
              ExamTree(topicCount: 6, leaves: 14, leavesToday: 3, size: 96),
            ],
          ),

          const _Heading('Pip niche'),
          // A Wrap, because the three sizes side by side are wider than a
          // narrow phone.
          Wrap(
            spacing: TendraSpace.s16,
            runSpacing: TendraSpace.s16,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              PipNiche(pose: _pose),
              PipNiche(size: PipNicheSize.medium, pose: _pose),
              PipNiche(size: PipNicheSize.small, pose: _pose),
            ],
          ),
          const SizedBox(height: TendraSpace.s12),
          Wrap(
            spacing: TendraSpace.s8,
            children: [
              for (final pose in PipPose.values)
                ChoiceChip(
                  label: Text(pose.name),
                  selected: pose == _pose,
                  onSelected: (_) => setState(() => _pose = pose),
                ),
            ],
          ),
          const SizedBox(height: TendraSpace.s48),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: TendraSpace.s32,
        bottom: TendraSpace.s12,
      ),
      child: Text(text, style: TendraText.section),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color);

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(TendraRadius.chip),
              border: Border.all(color: TendraColors.line),
            ),
          ),
          const SizedBox(height: TendraSpace.s4),
          Text(name, style: TendraText.caption),
        ],
      ),
    );
  }
}
