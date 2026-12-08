import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';

/// A form field with its label written above it, as in the Figma forms
/// ("Email address", "Topic name", ...).
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.bottomGap = 18,
  });

  final String label;
  final Widget child;

  /// Space under the field, before the next one.
  final double bottomGap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TendraText.label.copyWith(color: TendraColors.body),
          ),
          const SizedBox(height: TendraSpace.s8),
          child,
        ],
      ),
    );
  }
}

/// Message box shown above a form's main button when saving or signing in
/// fails (Figma "Form error"). It says what happened and how to fix it.
///
/// Pass [actionLabel] and [onAction] to add a link after the message, for
/// example "Sign in" when the email already has an account.
class FormErrorMessage extends StatelessWidget {
  const FormErrorMessage({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final errorText = TendraText.bodyS.copyWith(color: TendraColors.error);
    final hasAction = actionLabel != null && onAction != null;

    return Semantics(
      // Screen readers read the message as soon as it appears.
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: TendraSpace.s16),
        // The link is 44 px tall (a full touch target), so it brings its
        // own space above and below.
        padding: EdgeInsets.fromLTRB(14, 12, 14, hasAction ? 0 : 12),
        decoration: BoxDecoration(
          color: TendraColors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(TendraRadius.button),
          border: Border.all(color: TendraColors.error),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.error_outline,
                size: 18,
                color: TendraColors.error,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(message, style: errorText),
                  if (hasAction)
                    TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(
                        foregroundColor: TendraColors.forest,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(
                          TendraSize.minTouch,
                          TendraSize.minTouch,
                        ),
                        alignment: Alignment.centerLeft,
                        textStyle: TendraText.label.copyWith(
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      child: Text(actionLabel!),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A hairline with a word in the middle, e.g. "or" between two ways to
/// sign in (Figma "Divider with label").
class LabeledDivider extends StatelessWidget {
  const LabeledDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: TendraSpace.s12),
          child: Text(label, style: TendraText.caption),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

/// Shows a short message at the bottom of the screen.
void showTendraSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
