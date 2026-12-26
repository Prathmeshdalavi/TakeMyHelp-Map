import 'package:material_ui/material_ui.dart' hide Placeholder;

import '../data/tracking_models.dart';
import '../theme/tracking_theme.dart';
import 'motion.dart';
import 'parts.dart';

/// The draggable sheet about the helper: collapsed, half and expanded.
class HelperSheet extends StatelessWidget {
  const HelperSheet({
    super.key,
    required this.theme,
    required this.controller,
    required this.collapsed,
    required this.expanded,
    required this.snapshot,
    this.onCall,
    this.onHelp,
    this.inPanel = false,
  });

  static const double half = 0.372;

  /// Handle, one row and the bottom margin, as in the mock-up.
  static const double collapsedHeight = 88;

  final TrackingTheme theme;
  final DraggableScrollableController controller;

  /// Heights as fractions of the screen.
  final double collapsed;
  final double expanded;
  final TrackingSnapshot? snapshot;
  final VoidCallback? onCall;
  final VoidCallback? onHelp;

  /// In the narrow landscape panel, where large text leaves no room for the photo.
  final bool inPanel;

  List<double> get _middle => [if (half > collapsed && half < expanded) half];

  void _step(BuildContext context) {
    final stops = [collapsed, ..._middle, expanded];
    final next = stops.firstWhere(
      (s) => s > controller.size + 0.01,
      orElse: () => collapsed,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpTo(next);
    } else {
      controller.animateTo(
        next,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    controller: controller,
    initialChildSize: collapsed,
    minChildSize: collapsed,
    maxChildSize: expanded,
    snap: true,
    snapSizes: _middle,
    builder: (context, scroll) => DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [TrackingCard.shadow(theme)],
      ),
      child: Material(
        color: theme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(
            16 + MediaQuery.paddingOf(context).left,
            0,
            16 + MediaQuery.paddingOf(context).right,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _header(context),
            if (snapshot != null)
              _reveal(
                from: collapsed,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _details(snapshot!),
                ),
              ),
            // Past the half stop only: the mock-up's half sheet has no "Get help".
            if (snapshot != null && onHelp != null)
              _reveal(
                from: _middle.isEmpty ? collapsed : half,
                child: Column(children: _help()),
              ),
          ],
        ),
      ),
    ),
  );

  /// The handle over the first row. The handle answers over 48 dp; the row, drawn above it, wins
  /// where the two overlap.
  Widget _header(BuildContext context) {
    final data = snapshot;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Center(
            child: Semantics(
              button: true,
              label: 'Resize helper details',
              child: InkWell(
                key: const Key('sheet-handle'),
                onTap: () => _step(context),
                child: SizedBox(
                  width: 96,
                  height: 48,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: const EdgeInsets.only(top: 8),
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.hairline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        FadeSwitch(
          alignment: Alignment.topCenter,
          child: Padding(
            key: ValueKey(data == null),
            padding: EdgeInsets.only(top: data == null ? 24 : 22),
            child: data == null
                ? _placeholders()
                : inPanel
                ? LayoutBuilder(
                    builder: (context, box) => _row(
                      data.helper,
                      photo:
                          box.maxWidth >=
                          MediaQuery.textScalerOf(context).scale(150),
                    ),
                  )
                : _row(data.helper),
          ),
        ),
      ],
    );
  }

  Widget _placeholders() => Shimmer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Placeholder(theme: theme, margin: EdgeInsets.zero),
        Placeholder(
          theme: theme,
          widthFactor: 0.5,
          margin: const EdgeInsets.only(top: 8),
        ),
      ],
    ),
  );

  Widget _row(HelperSummary helper, {bool photo = true}) {
    final name = helper.firstName;
    final rating = helper.rating;
    final url = helper.photoUrl;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          if (photo) ...[
            CircleAvatar(
              radius: 22,
              backgroundColor: theme.primaryTint,
              foregroundColor: theme.ink,
              foregroundImage: url == null ? null : NetworkImage(url),
              onForegroundImageError: url == null ? null : (_, _) {},
              child: Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: theme.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (rating != null)
                  Text(
                    '★ ${rating.toStringAsFixed(1)}',
                    semanticsLabel: 'Rated ${rating.toStringAsFixed(1)}',
                    style: TextStyle(color: theme.inkMuted, fontSize: 13),
                  ),
              ],
            ),
          ),
          if (onCall != null)
            PrimaryButton(theme: theme, label: 'Call', onPressed: onCall!),
        ],
      ),
    );
  }

  /// Fades its child in as the sheet rises above [from]; out of reach until then.
  Widget _reveal({required double from, required Widget child}) =>
      ListenableBuilder(
        listenable: controller,
        child: child,
        builder: (context, child) {
          final size = controller.isAttached ? controller.size : collapsed;
          final shown = ((size - from - 0.005) / 0.04).clamp(0.0, 1.0);
          return IgnorePointer(
            ignoring: shown == 0,
            child: ExcludeSemantics(
              excluding: shown == 0,
              child: Opacity(opacity: shown, child: child),
            ),
          );
        },
      );

  List<Widget> _details(TrackingSnapshot data) {
    final helper = data.helper;
    return [
      const SizedBox(height: 10),
      if (helper.serviceName != null)
        Text(
          helper.serviceName!,
          style: TextStyle(
            color: theme.ink,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      _Stages(theme: theme, stage: data.stage),
      if (data.addressLabel != null)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(
            'Home · ${data.addressLabel}',
            style: TextStyle(color: theme.inkMuted, fontSize: 13),
          ),
        ),
    ];
  }

  List<Widget> _help() => [
    Divider(height: 32, color: theme.hairline),
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.help_outline, color: theme.ink),
      title: Text('Get help', style: TextStyle(color: theme.ink)),
      onTap: onHelp,
    ),
  ];
}

/// Assigned, on the way, arrived. The current one is marked by weight, not colour alone.
class _Stages extends StatelessWidget {
  const _Stages({required this.theme, required this.stage});

  final TrackingTheme theme;
  final TrackingStage stage;

  @override
  Widget build(BuildContext context) {
    const steps = [
      (TrackingStage.assigned, 'Assigned'),
      (TrackingStage.onTheWay, 'On the way'),
      (TrackingStage.arrived, 'Arrived'),
    ];
    return Wrap(
      spacing: 4,
      children: [
        for (final (step, label) in steps) ...[
          if (step != TrackingStage.assigned)
            ExcludeSemantics(
              child: Text(
                '→',
                style: TextStyle(color: theme.inkMuted, fontSize: 13),
              ),
            ),
          Semantics(
            selected: step == stage,
            child: Text(
              label,
              style: TextStyle(
                color: step == stage ? theme.ink : theme.inkMuted,
                fontSize: 13,
                fontWeight: step == stage ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
