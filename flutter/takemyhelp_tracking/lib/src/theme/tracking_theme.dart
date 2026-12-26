import 'package:flutter/painting.dart';

/// The colours of the tracking screen. Text on [primary] is [ink]: white on it is hard to read.
/// Problems are shown with words and icons, so there is no red or green.
class TrackingTheme {
  const TrackingTheme({
    this.primary = const Color(0xFFFF6200),
    this.primaryLight = const Color(0xFFFF8133),
    this.primaryTint = const Color(0xFFFFF2EB),
    this.ink = const Color(0xFF111111),
    this.surface = const Color(0xFFFFFFFF),
  });

  /// The TakeMyHelp colours.
  const TrackingTheme.takeMyHelp() : this();

  final Color primary;
  final Color primaryLight;
  final Color primaryTint;
  final Color ink;
  final Color surface;

  Color get inkMuted => ink.withValues(alpha: 0.64);
  Color get hairline => ink.withValues(alpha: 0.10);

  /// For the main button and the arrival banner only.
  LinearGradient get primaryGradient =>
      LinearGradient(colors: [primary, primaryLight]);
}
