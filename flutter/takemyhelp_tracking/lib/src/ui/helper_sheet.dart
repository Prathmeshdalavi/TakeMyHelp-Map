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

  static const double half = 0.45;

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
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Semantics(
              button: true,
              label: 'Resize helper details',
              child: InkWell(
                key: const Key('sheet-handle'),
                onTap: () => _step(context),
                child: SizedBox(
                  height: 28,
                  child: Center(
                    child: Container(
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
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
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
            PrimaryButton(
              theme: theme,
              label: 'Call',
              icon: Icons.call,
              onPressed: onCall!,
            ),
        ],
      ),
      const SizedBox(height: 24),
      if (helper.serviceName != null)
        Text(
          helper.serviceName!,
          style: TextStyle(
            color: theme.ink,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      _Stages(theme: theme, stage: data.stage),
      if (data.addressLabel != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            data.addressLabel!,
            style: TextStyle(color: theme.inkMuted),
          ),
        ),
      if (onHelp != null) ...[
        Divider(height: 32, color: theme.hairline),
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

/// Assigned, on the way, arrived. The current one is marked by weight and a dot, not colour alone.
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
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          for (final (step, label) in steps)
            Semantics(
              selected: step == stage,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    step == stage ? Icons.circle : Icons.circle_outlined,
                    size: 10,
                    color: step == stage ? theme.primary : theme.inkMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      color: step == stage ? theme.ink : theme.inkMuted,
                      fontWeight: step == stage
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
