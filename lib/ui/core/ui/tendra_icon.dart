import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Paths of Tendra's line icons (24 px, 2 px stroke, exported from Figma).
abstract final class TendraIcons {
  static const home = 'assets/icons/home.svg';
  static const calendar = 'assets/icons/calendar.svg';
  static const leaf = 'assets/icons/leaf.svg';
  static const user = 'assets/icons/user.svg';
  static const plus = 'assets/icons/plus.svg';
}

/// Draws one of the [TendraIcons] in a single colour.
///
/// The icon is decoration: always put words next to it, or give the button
/// around it a label, so screen readers have something to read.
class TendraIcon extends StatelessWidget {
  const TendraIcon(
    this.asset, {
    super.key,
    required this.color,
    this.size = 24,
  });

  /// One of the [TendraIcons] paths.
  final String asset;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      // Repaints every stroke of the icon in [color].
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
  }
}
