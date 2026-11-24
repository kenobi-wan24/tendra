import 'package:flutter/material.dart';

/// Tendra's colour palette.
///
/// Values were sampled from the Figma exports (Welcome, Home, Exam details,
/// Focus session). Use these names in widgets instead of raw hex codes so the
/// whole app stays consistent and themes can be added later.
abstract final class TendraColors {
  // Backgrounds and surfaces
  static const ivory = Color(0xFFF7F2E8); // screen background
  static const surface = Color(0xFFFCF9F3); // cards, sheets, nav bar
  static const mint = Color(0xFFE9EFE4); // input fields, selected tiles
  static const mintSoft = Color(0xFFF0F4EC); // gentle highlight areas

  // Brand greens
  static const forest = Color(0xFF173F35); // primary: buttons, hero cards, titles
  static const forestLight = Color(0xFF285949); // secondary dark green
  static const sage = Color(0xFF7C9A6D); // progress bars, completed checks

  // Warm accents
  static const sunlight = Color(0xFFE9BA52); // leaf / highlight accent
  static const sunlightSoft = Color(0xFFF4E4B7); // pale yellow button on dark cards
  static const bark = Color(0xFF8B6250); // italic emphasis, "needs attention" accents

  // Text and lines
  static const ink = forest; // headings
  static const body = Color(0xFF3F4A44); // regular text
  static const muted = Color(0xFF68736B); // captions, helper text
  static const line = Color(0xFFDADDD4); // dividers and borders

  // Feedback
  static const error = Color(0xFFB3412F);
}
