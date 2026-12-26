import 'package:material_ui/material_ui.dart';

import '../theme/tracking_theme.dart';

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

/// A 48 dp round button over the map.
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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [TrackingCard.shadow(theme)],
    ),
    child: Material(
      color: theme.surface,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: label,
        color: theme.ink,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        onPressed: busy ? null : onPressed,
        icon: busy
            ? SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: theme.ink,
                ),
              )
            : Icon(icon),
      ),
    ),
  );
}

/// The main action: the orange gradient with dark text.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.theme,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final TrackingTheme theme;
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: Ink(
      decoration: BoxDecoration(
        gradient: theme.primaryGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Semantics(
          button: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: theme.ink),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: theme.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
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
  });

  final TrackingTheme theme;
  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: widthFactor,
    alignment: Alignment.centerLeft,
    child: Container(
      height: height,
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: theme.hairline,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    ),
  );
}
