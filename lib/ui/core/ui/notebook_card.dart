import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';

/// The colour of a [NotebookCard].
enum NotebookCardTone {
  /// Paper surface with a hairline: most cards.
  paper,

  /// Forest fill: the one card a screen leads with (Home's up next, the
  /// Progress summary). Text on it uses [TendraColors.onDark].
  forest,
}

/// A card in the Growing Notebook (owner request, 10 Dec 2026).
///
/// One corner is rounder than the other three so the card reads as drawn
/// by hand. No shadow. It is a [Material], so taps inside it ripple.
class NotebookCard extends StatelessWidget {
  const NotebookCard({
    super.key,
    required this.child,
    this.tone = NotebookCardTone.paper,
    this.padding = const EdgeInsets.all(TendraSpace.s16),
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final NotebookCardTone tone;
  final EdgeInsetsGeometry padding;

  /// Makes the whole card a button.
  final VoidCallback? onTap;

  /// Read out for a tappable card instead of its parts.
  final String? semanticLabel;

  static const shape = BorderRadius.only(
    topLeft: Radius.circular(TendraRadius.chip),
    topRight: Radius.circular(TendraRadius.chip),
    bottomLeft: Radius.circular(TendraRadius.chip),
    bottomRight: Radius.circular(TendraRadius.sheet),
  );

  @override
  Widget build(BuildContext context) {
    final forest = tone == NotebookCardTone.forest;
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, child: content);
    }
    final card = Material(
      color: forest ? TendraColors.forest : TendraColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: shape,
        side: forest
            ? BorderSide.none
            : const BorderSide(color: TendraColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
    final label = semanticLabel;
    if (label == null) return card;
    return Semantics(
      button: onTap != null,
      label: label,
      excludeSemantics: true,
      child: card,
    );
  }
}
