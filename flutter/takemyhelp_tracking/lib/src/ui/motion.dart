import 'package:material_ui/material_ui.dart';

/// How long cards, banners and buttons take to change, or nothing with reduced motion.
Duration transition(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 250);

/// Cross-fades from one [child] to the next when its key changes. What is leaving can be neither
/// tapped nor read out.
class FadeSwitch extends StatelessWidget {
  const FadeSwitch({
    super.key,
    required this.child,
    this.from = Offset.zero,
    this.alignment = Alignment.center,
    this.fit = StackFit.loose,
  });

  final Widget child;

  /// Where a new child slides in from, in its own sizes.
  final Offset from;
  final AlignmentGeometry alignment;
  final StackFit fit;

  static Widget _layer(Widget child, {required bool leaving}) => IgnorePointer(
    key: child.key,
    ignoring: leaving,
    child: ExcludeSemantics(excluding: leaving, child: child),
  );

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: transition(context),
    switchInCurve: Curves.easeOut,
    switchOutCurve: Curves.easeIn,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(begin: from, end: Offset.zero).animate(animation),
        child: child,
      ),
    ),
    layoutBuilder: (current, previous) => Stack(
      alignment: alignment,
      fit: fit,
      clipBehavior: Clip.none,
      children: [
        for (final old in previous) _layer(old, leaving: true),
        if (current != null) _layer(current, leaving: false),
      ],
    ),
    child: child,
  );
}

/// Shrinks its child a little while a finger is on it.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (mounted && _down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled ? (_) => _set(true) : null,
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down && !MediaQuery.disableAnimationsOf(context) ? 0.95 : 1,
      duration: const Duration(milliseconds: 100),
      child: widget.child,
    ),
  );
}

/// A highlight sweeping over placeholders. It stands still with reduced motion, and is gone, with
/// its ticker, once the content arrives.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sweep.stop();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _sweep,
        child: widget.child,
        builder: (context, child) {
          // From wholly left of the placeholders to wholly right of them.
          final x = _sweep.value * 4 - 2;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment(x - 1, 0),
              end: Alignment(x + 1, 0),
              colors: const [
                Color(0x00FFFFFF),
                Color(0xB3FFFFFF),
                Color(0x00FFFFFF),
              ],
            ).createShader(bounds),
            child: child,
          );
        },
      ),
    );
  }
}
