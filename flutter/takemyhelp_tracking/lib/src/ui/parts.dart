import 'package:material_ui/material_ui.dart';

import '../theme/tracking_theme.dart';
import 'motion.dart';

/// A white floating surface with the one soft shadow.
class TrackingCard extends StatelessWidget {
  const TrackingCard({
    super.key,
    required this.theme,
    required this.child,
    this.gradient = false,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 12),
  });

  final TrackingTheme theme;
  final Widget child;
  final bool gradient;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: gradient ? null : theme.surface,
      gradient: gradient ? theme.primaryGradient : null,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [shadow(theme)],
    ),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: theme.ink),
      child: child,
    ),
  );

  static BoxShadow shadow(TrackingTheme theme) => BoxShadow(
    color: theme.ink.withValues(alpha: 0.12),
    blurRadius: 24,
    offset: const Offset(0, 8),
  );
}

/// A 40 dp white circle over the map that responds over 48 dp.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.theme,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final TrackingTheme theme;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final onTap = busy ? null : onPressed;
    return Tooltip(
      message: label,
      child: Pressable(
        enabled: !busy,
        child: Semantics(
          button: true,
          enabled: !busy,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [TrackingCard.shadow(theme)],
                  ),
                  child: Material(
                    color: theme.surface,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onTap,
                      child: SizedBox.square(
                        dimension: 40,
                        child: Center(
                          child: busy
                              ? SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: theme.ink,
                                  ),
                                )
                              : Icon(icon, size: 20, color: theme.ink),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The main action: the orange gradient with dark text. 44 dp high, responding over 48 dp.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.theme,
    required this.label,
    required this.onPressed,
  });

  final TrackingTheme theme;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    child: Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Ink(
              decoration: BoxDecoration(
                gradient: theme.primaryGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      label,
                      style: TextStyle(
                        color: theme.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A grey bar standing for content that has not arrived.
class Placeholder extends StatelessWidget {
  const Placeholder({
    super.key,
    required this.theme,
    this.widthFactor = 1,
    this.height = 14,
    this.margin = const EdgeInsets.symmetric(vertical: 4),
  });

  final TrackingTheme theme;
  final double widthFactor;
  final double height;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: widthFactor,
    alignment: Alignment.centerLeft,
    child: Container(
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: theme.hairline,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    ),
  );
}
