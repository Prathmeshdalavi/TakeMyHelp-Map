import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

/// WCAG contrast ratio of two opaque colours.
double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  const theme = TrackingTheme.takeMyHelp();

  test('uses the brand colours', () {
    expect(theme.primary, const Color(0xFFFF6200));
    expect(theme.ink, const Color(0xFF111111));
    expect(theme.surface, const Color(0xFFFFFFFF));
  });

  test('text is readable on every background it is used on', () {
    for (final background in [
      theme.primary,
      theme.primaryLight,
      theme.primaryTint,
      theme.surface,
    ]) {
      expect(contrast(theme.ink, background), greaterThan(4.5));
    }
    final muted = Color.alphaBlend(theme.inkMuted, theme.surface);
    expect(contrast(muted, theme.surface), greaterThan(4.5));
  });
}
