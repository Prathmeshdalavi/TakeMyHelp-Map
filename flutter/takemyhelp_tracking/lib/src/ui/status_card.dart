import 'package:material_ui/material_ui.dart' hide Placeholder;

import '../state/view_state.dart';
import '../theme/tracking_theme.dart';
import 'format.dart';
import 'parts.dart';

/// Headline, arrival time, distance and age, or their absence.
class StatusCard extends StatelessWidget {
  const StatusCard({
    super.key,
    required this.theme,
    required this.state,
    required this.compact,
    required this.canCall,
    required this.onRetry,
    this.onViewBooking,
  });

  final TrackingTheme theme;
  final TrackingViewState state;

  /// Short screens put the arrival time and distance on one line.
  final bool compact;
  final bool canCall;
  final VoidCallback onRetry;
  final VoidCallback? onViewBooking;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    final name = snapshot?.helper.firstName ?? '';
    final minutes = state.minutesSinceUpdate;
    switch (state.phase) {
      case TrackingPhase.loading:
        return TrackingCard(
          theme: theme,
          child: Semantics(
            label: 'Loading tracking',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Placeholder(theme: theme, widthFactor: 0.6),
                Placeholder(theme: theme, widthFactor: 0.35, height: 28),
              ],
            ),
          ),
        );
      case TrackingPhase.arrived:
        return TrackingCard(
          theme: theme,
          gradient: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _headline('$name has arrived', size: 22),
              if (onViewBooking != null)
                _textButton('View booking', onViewBooking!),
            ],
          ),
        );
      case TrackingPhase.waitingForLocation:
        return _plain(
          '$name is assigned',
          "We'll show them on the map when their location arrives.",
        );
      case TrackingPhase.helperOffline:
        return _plain(
          "We can't see $name's location",
          [
            if (minutes != null) '${formatAge(minutes, live: false)}.',
            if (canCall) 'You can call $name.',
          ].join(' '),
        );
      case TrackingPhase.failed:
        return _plain(
          snapshot == null
              ? "Couldn't load tracking"
              : 'Tracking stopped updating',
          minutes == null ? '' : formatAge(minutes, live: false),
          action: _textButton('Try again', onRetry),
        );
      case TrackingPhase.networkLost when snapshot == null:
        return _plain("You're offline", 'Waiting for a connection.');
      case TrackingPhase.ended:
        return const SizedBox.shrink();
      case TrackingPhase.live ||
          TrackingPhase.stale ||
          TrackingPhase.networkLost:
        return _travelling(name, minutes);
    }
  }

  Widget _travelling(String name, int? minutes) {
    final assigned = state.snapshot!.stage.name == 'assigned';
    final was = state.phase == TrackingPhase.networkLost ? 'was' : 'is';
    final eta = state.eta;
    final arrival = eta == null
        ? null
        : '${state.etaIsApproximate ? 'about ' : ''}${formatArrival(eta)}';
    final meters = state.remainingMeters;
    final age = minutes == null
        ? null
        : formatAge(minutes, live: state.phase != TrackingPhase.stale);
    final detail = [
      if (meters != null) formatDistance(meters),
      ?age,
    ].join(' · ');

    return TrackingCard(
      theme: theme,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _headline('$name $was ${assigned ? 'assigned' : 'on the way'}'),
          if (arrival == null)
            const Text(
              'Arrival time unavailable',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            )
          else
            Text(
              arrival,
              style: TextStyle(
                fontSize: compact ? 24 : 32,
                height: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (detail.isNotEmpty) _muted(detail),
        ],
      ),
    );
  }

  Widget _plain(String title, String detail, {Widget? action}) => TrackingCard(
    theme: theme,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _headline(title, size: 18),
        if (detail.isNotEmpty) _muted(detail),
        ?action,
      ],
    ),
  );

  // Read out when it changes. The numbers below it change too often to announce.
  Widget _headline(String text, {double size = 15}) => Semantics(
    liveRegion: true,
    header: true,
    child: Text(
      text,
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w600),
    ),
  );

  Widget _muted(String text) =>
      Text(text, style: TextStyle(fontSize: 13, color: theme.inkMuted));

  Widget _textButton(String label, VoidCallback onPressed) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: theme.ink,
      padding: EdgeInsets.zero,
      minimumSize: const Size(48, 48),
    ),
    onPressed: onPressed,
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}
