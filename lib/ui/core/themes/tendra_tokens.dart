/// Spacing steps. Use these instead of loose numbers so gaps stay regular.
abstract final class TendraSpace {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;

  /// Left and right page margin (the Figma frames are 402 wide with 354 of
  /// content).
  static const double page = 24;
}

/// Corner radii.
abstract final class TendraRadius {
  static const double chip = 8;
  static const double input = 12;
  static const double button = 14; // buttons are not pills
  static const double card = 16;
  static const double sheet = 28;
}

/// Fixed sizes that several widgets share.
abstract final class TendraSize {
  /// Smallest allowed touch target.
  static const double minTouch = 44;

  static const double buttonHeight = 52;
  static const double quietButtonHeight = 44;

  /// Bottom navigation height, before the phone's safe area is added.
  static const double navHeight = 84;
}
