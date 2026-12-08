import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';

/// The header of a full-screen page, in the same voice as Welcome, the
/// sign-in screens and Home:
///
///   (back)
///   OVERLINE
///   Serif title *italic accent*
///   One sentence that says what the page is for.
class TendraPageHeader extends StatelessWidget {
  const TendraPageHeader({
    super.key,
    required this.overline,
    required this.title,
    this.titleAccent,
    this.subtitle,
    this.onBack,
  });

  final String overline;

  /// Upright part of the title, e.g. "When can you".
  final String title;

  /// Last word(s) of the title in italic bark, e.g. "study?". One space is
  /// put between [title] and this.
  final String? titleAccent;

  final String? subtitle;

  /// Shows a round back button when not null.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final accent = titleAccent;
    final sentence = subtitle;
    final back = onBack;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (back != null) ...[
          CircleIconButton(
            icon: Icons.chevron_left,
            tooltip: 'Back',
            onPressed: back,
          ),
          const SizedBox(height: TendraSpace.s24),
        ],
        Text(overline, style: TendraText.overline),
        const SizedBox(height: TendraSpace.s8),
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              text: title,
              children: [
                if (accent != null)
                  TextSpan(
                    text: ' $accent',
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      color: TendraColors.bark,
                    ),
                  ),
              ],
            ),
            style: TendraText.headline,
          ),
        ),
        if (sentence != null) ...[
          const SizedBox(height: TendraSpace.s8),
          Text(sentence, style: TendraText.body),
        ],
      ],
    );
  }
}
