import 'package:material_ui/material_ui.dart' hide Placeholder;

import '../data/tracking_models.dart';
import '../theme/tracking_theme.dart';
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
  });

  static const double half = 0.375;

  /// Handle, one row and the bottom margin, as in the mock-up.
  static const double collapsedHeight = 90;

  final TrackingTheme theme;
  final DraggableScrollableController controller;

  /// Heights as fractions of the screen.
  final double collapsed;
  final double expanded;
  final TrackingSnapshot? snapshot;
  final VoidCallback? onCall;
  final VoidCallback? onHelp;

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
            16,
            0,
            16,
            18 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Semantics(
              button: true,
              label: 'Resize helper details',
              child: InkWell(
                key: const Key('sheet-handle'),
                onTap: () => _step(context),
                child: SizedBox(
                  height: 24,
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
            ..._content(),
          ],
        ),
      ),
    ),
  );

  List<Widget> _content() {
    final data = snapshot;
    if (data == null) {
      return [
        Placeholder(theme: theme),
        Placeholder(theme: theme, widthFactor: 0.5),
      ];
    }
    final helper = data.helper;
    final name = helper.firstName;
    final rating = helper.rating;
    final photo = helper.photoUrl;
    return [
      Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: theme.primaryTint,
            foregroundColor: theme.ink,
            foregroundImage: photo == null ? null : NetworkImage(photo),
            onForegroundImageError: photo == null ? null : (_, _) {},
            child: Text(
              name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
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
      // Out of sight while collapsed, so that nothing is cut off at the bottom edge.
      ListenableBuilder(
        listenable: controller,
        builder: (context, child) => Visibility(
          visible: controller.isAttached && controller.size > collapsed + 0.01,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: child!,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _details(data),
        ),
      ),
    ];
  }

  List<Widget> _details(TrackingSnapshot data) {
    final helper = data.helper;
    return [
      const SizedBox(height: 12),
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
      if (onHelp != null) ...[
        const SizedBox(height: 96),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.help_outline, color: theme.ink),
          title: Text('Get help', style: TextStyle(color: theme.ink)),
          onTap: onHelp,
        ),
      ],
    ];
  }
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
