import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

import '../data/tracking_models.dart';

/// Metres east and north from [a] to [b]. Flat-earth, close enough over the few hundred metres a
/// marker glides.
(double, double) _offset(LatLng a, LatLng b) {
  const perDegree = 111320.0;
  return (
    (b.longitude - a.longitude) *
        perDegree *
        math.cos(a.latitude * math.pi / 180),
    (b.latitude - a.latitude) * perDegree,
  );
}

double metresBetween(LatLng a, LatLng b) {
  final (east, north) = _offset(a, b);
  return math.sqrt(east * east + north * north);
}

double _bearing(LatLng a, LatLng b) {
  final (east, north) = _offset(a, b);
  return (math.atan2(east, north) * 180 / math.pi + 360) % 360;
}

/// From [a] towards [b] degrees by [t], the short way round.
double turn(double a, double b, double t) {
  final difference = (b - a + 540) % 360 - 180;
  return (a + difference * t + 360) % 360;
}

double _length(List<LatLng> path) {
  var total = 0.0;
  for (var i = 1; i < path.length; i++) {
    total += metresBetween(path[i - 1], path[i]);
  }
  return total;
}

/// The point of [path] nearest to [point]: its segment, itself and its distance from [point].
(int, LatLng, double) _project(List<LatLng> path, LatLng point) {
  var best = (0, path.first, metresBetween(path.first, point));
  for (var i = 0; i < path.length - 1; i++) {
    final (x, y) = _offset(path[i], path[i + 1]);
    final (px, py) = _offset(path[i], point);
    final squared = x * x + y * y;
    final t = squared == 0 ? 0.0 : ((px * x + py * y) / squared).clamp(0, 1);
    final on = LatLng(
      path[i].latitude + (path[i + 1].latitude - path[i].latitude) * t,
      path[i].longitude + (path[i + 1].longitude - path[i].longitude) * t,
    );
    final away = metresBetween(on, point);
    if (away < best.$3) best = (i, on, away);
  }
  return best;
}

/// A position this close to the route is taken to be on it.
const double _onRoute = 30;

/// The way from [from] to [to]: along [route] when both lie on it, otherwise straight.
List<LatLng> wayBetween(LatLng from, LatLng to, List<LatLng> route) {
  if (route.length >= 2) {
    final (first, _, fromAway) = _project(route, from);
    final (last, _, toAway) = _project(route, to);
    if (fromAway <= _onRoute && toAway <= _onRoute && last >= first) {
      return [from, ...route.sublist(first + 1, last + 1), to];
    }
  }
  return [from, to];
}

/// The helper marker at one moment.
@immutable
class MarkerPose {
  const MarkerPose(this.position, this.heading, [this.ahead = const []]);

  final LatLng position;
  final double heading;

  /// What is left of the current glide, after [position].
  final List<LatLng> ahead;

  /// The route to draw: it starts at the marker, not at the position the marker is still gliding to.
  List<LatLng> joinedTo(List<LatLng> route) {
    if (route.isEmpty || ahead.isEmpty) return route;
    if (metresBetween(ahead.last, route.first) > _onRoute) return route;
    return [position, ...ahead, ...route.skip(1)];
  }
}

/// Where the marker is between two reported positions.
class MarkerMotion {
  /// A longer jump than this is not travel.
  static const double jumpBeyond = 500;

  /// Below this the helper is standing, and the arrow does not turn.
  static const double turnBeyond = 5;

  /// How far into a new stretch of road the arrow finishes turning.
  static const double turnOver = 15;

  static const Duration shortest = Duration(milliseconds: 500);
  static const Duration longest = Duration(seconds: 5);

  List<LatLng> _path = const [];
  List<LatLng> _route = const [];
  double _from = 0;
  double? _to;
  HelperFix? _fix;
  MarkerPose? _pose;

  MarkerPose? get pose => _pose;

  /// Takes the next report. Returns how long the glide to it lasts; zero means it moved at once.
  Duration aim(
    HelperFix fix,
    List<LatLng> route, {
    required bool glide,
    required Duration staleAfter,
  }) {
    final previous = _fix;
    final shown = _pose;
    final road = _route;
    _fix = fix;
    _route = route;
    final distance = previous == null
        ? 0.0
        : metresBetween(previous.position, fix.position);
    final gap = previous == null
        ? Duration.zero
        : fix.recordedAt.difference(previous.recordedAt);
    // A first position, a return after silence or a leap: show it where it is.
    if (!glide ||
        previous == null ||
        shown == null ||
        gap >= staleAfter ||
        distance > jumpBeyond) {
      _path = const [];
      _pose = MarkerPose(
        fix.position,
        fix.headingDegrees ??
            (previous != null && distance >= turnBeyond
                ? _bearing(previous.position, fix.position)
                : shown?.heading ?? 0),
      );
      return Duration.zero;
    }
    _from = shown.heading;
    // What was left of the last glide, then on to the new report.
    final rest = shown.ahead.isEmpty
        ? [shown.position]
        : [shown.position, ...shown.ahead];
    _path = [...rest, ...wayBetween(rest.last, fix.position, road).skip(1)];
    if (_length(_path) < turnBeyond) {
      _path = const [];
      _pose = MarkerPose(fix.position, shown.heading);
      return Duration.zero;
    }
    _to = fix.headingDegrees;
    _pose = MarkerPose(shown.position, shown.heading, _path.sublist(1));
    if (gap < shortest) return shortest;
    return gap > longest ? longest : gap;
  }

  /// Moves to [t] of the glide, from 0 to 1.
  void advance(double t) {
    if (_path.isEmpty) return;
    var left = _length(_path) * t.clamp(0, 1);
    var before = _from;
    for (var i = 0; i < _path.length - 1; i++) {
      final a = _path[i];
      final b = _path[i + 1];
      final leg = metresBetween(a, b);
      if (left < leg) {
        final s = left / leg;
        _pose = MarkerPose(
          LatLng(
            a.latitude + (b.latitude - a.latitude) * s,
            a.longitude + (b.longitude - a.longitude) * s,
          ),
          turn(before, _bearing(a, b), math.min(1, left / turnOver)),
          _path.sublist(i + 1),
        );
        return;
      }
      left -= leg;
      if (leg > 0) before = _bearing(a, b);
    }
    final end = _path.last;
    _pose = MarkerPose(end, _to ?? _bearing(_path[_path.length - 2], end));
    _path = const [];
  }

  void reset() {
    _path = const [];
    _route = const [];
    _fix = null;
    _pose = null;
  }
}

/// Rebuilds only its child as the marker glides, at most about 30 times a second. Frames stop while
/// the app is in the background, and with them the glide.
class MovingMarker extends StatefulWidget {
  const MovingMarker({
    super.key,
    required this.fix,
    required this.route,
    required this.assignmentId,
    required this.glide,
    required this.staleAfter,
    required this.builder,
  });

  /// Null when no marker may be shown.
  final HelperFix? fix;
  final List<LatLng> route;

  /// Nothing of one helper's movement carries over to another's.
  final String? assignmentId;

  /// False with reduced motion, and for a marker that is not live.
  final bool glide;
  final Duration staleAfter;
  final Widget Function(BuildContext context, MarkerPose? pose) builder;

  @override
  State<MovingMarker> createState() => _MovingMarkerState();
}

class _MovingMarkerState extends State<MovingMarker>
    with SingleTickerProviderStateMixin {
  static const _frame = Duration(milliseconds: 33);

  late final AnimationController _clock = AnimationController(vsync: this)
    ..addListener(_tick);
  final _motion = MarkerMotion();
  Duration _drawn = Duration.zero;

  @override
  void initState() {
    super.initState();
    _aim();
  }

  @override
  void didUpdateWidget(MovingMarker old) {
    super.didUpdateWidget(old);
    if (old.assignmentId != widget.assignmentId) {
      _motion.reset();
      _aim();
    } else if (!_sameReport(old.fix, widget.fix)) {
      _aim();
    } else if (!widget.glide && _clock.isAnimating) {
      _clock.stop();
      _motion.advance(1);
    }
  }

  // A source that polls may send the last report again: the glide to it carries on.
  static bool _sameReport(HelperFix? a, HelperFix? b) =>
      identical(a, b) ||
      (a != null &&
          b != null &&
          a.position == b.position &&
          a.recordedAt == b.recordedAt);

  void _aim() {
    final fix = widget.fix;
    _clock.stop();
    if (fix == null) {
      _motion.reset();
      return;
    }
    final time = _motion.aim(
      fix,
      widget.route,
      glide: widget.glide,
      staleAfter: widget.staleAfter,
    );
    if (time == Duration.zero) return;
    _drawn = Duration.zero;
    _clock
      ..duration = time
      ..forward(from: 0);
  }

  void _tick() {
    final elapsed = _clock.lastElapsedDuration ?? Duration.zero;
    if (_clock.value < 1 && elapsed - _drawn < _frame) return;
    _drawn = elapsed;
    setState(() => _motion.advance(_clock.value));
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _motion.pose);
}
