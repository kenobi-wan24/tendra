import 'package:flutter/material.dart';

/// Tendra's colour palette ("The Growing Notebook").
///
/// The values match the Figma variable collection "Tendra". Use these names
/// in widgets instead of raw hex codes so the whole app stays consistent.
///
/// Each colour has one job. Keep to it:
/// - [sage] means growth only: done, studied minutes, leaves.
/// - [sunlight] means "today" or "needs you", at most once per screen.
/// - [bark] means the ground line, moved and interrupted.
abstract final class TendraColors {
  // Page and surfaces
  static const ivory = Color(0xFFF7F2E8); // "Paper": the page background
  static const surface = Color(0xFFFCF9F3); // nav bar, previews
  static const mint = Color(0xFFE9EFE4); // Pip window, up-next panel
  static const mintSoft = Color(0xFFF0F4EC); // gentle highlight areas

  // Greens
  static const forest = Color(0xFF173F35); // ink, primary button
  static const forestLight = Color(0xFF285949); // secondary ink
  static const sage = Color(0xFF7C9A6D); // growth only

  // Warm colours
  static const sunlight = Color(0xFFE9BA52); // "today" / "needs you"
  static const sunlightSoft = Color(0xFFF4E4B7);
  static const bark = Color(0xFF8B6250); // ground line, moved, interrupted

  // Text and lines
  static const ink = forest; // headings
  static const body = Color(0xFF3F4A44); // regular text
  static const muted = Color(0xFF5F6A62); // captions, helper text
  static const onDark = Color(0xFFF7F2E8); // text on a forest fill
  static const onDarkMuted = Color(0xFFBFD0C2); // captions on a forest fill
  static const onDarkTrack = Color(0xFF2C5A4D); // empty bar on a forest fill
  static const line = Color(0xFFDADDD4); // hairlines

  // Feedback
  static const error = Color(0xFFB3412F);

  // Pip only. Never use these for anything else.
  static const pipCream = Color(0xFFF8EBD0);
  static const pipOutline = Color(0xFF7A5444);
  static const pipHoodShade = Color(0xFF5E8250);
  static const pipHoodLight = Color(0xFFA9C29A);
  static const pipBlush = Color(0xFFE8A38A);
}

/// The accent colours a student can pick from.
///
/// The accent changes buttons and progress fills only. Status colours never
/// change, and the accent never touches scheduling, data or progress.
enum TendraAccent {
  forest('Forest', Color(0xFF173F35)),
  lake('Lake', Color(0xFF1F4E5F)),
  plum('Plum', Color(0xFF4A3352)),
  clay('Clay', Color(0xFF7A4A2E));

  const TendraAccent(this.label, this.color);

  /// Name shown to the student.
  final String label;
  final Color color;
}
