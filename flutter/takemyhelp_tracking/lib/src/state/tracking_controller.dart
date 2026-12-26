import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/tracking_models.dart';
import '../data/tracking_source.dart';
import 'freshness.dart';
import 'view_state.dart';

/// Turns a [TrackingSource] and the passing of time into a [TrackingViewState].
///
/// Listeners of the controller are told only when the view state changes. Movement is reported
/// separately, by [helperFix]. The controller does not dispose the source.
class TrackingController extends ChangeNotifier {
  TrackingController(
    this.source, {
    this.freshness = const FreshnessPolicy(),
    this.loadTimeout = const Duration(seconds: 15),
    this.tick = const Duration(seconds: 1),
    this._clock = DateTime.now,
  });

  final TrackingSource source;
  final FreshnessPolicy freshness;
  final Duration loadTimeout;
  final Duration tick;
  final DateTime Function() _clock;

  final ValueNotifier<HelperFix?> _fix = ValueNotifier(null);

  /// The last accepted helper position.
  ValueListenable<HelperFix?> get helperFix => _fix;

  TrackingViewState _state = const TrackingViewState(
    phase: TrackingPhase.loading,
  );
  TrackingViewState get state => _state;

  StreamSubscription<TrackingUpdate>? _subscription;
  Timer? _ticker;
  Timer? _timeout;
  TrackingSnapshot? _snapshot;
  TrackingConnection _connection = TrackingConnection.connecting;
  bool _failed = false;
  bool _started = false;
  bool _disposed = false;
  int _attempt = 0;

  /// Begins watching. Calling it again does nothing.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _listen();
  }

  /// Tries again after a failure. What was already known stays on screen.
  Future<void> retry() async {
    if (!_started || _disposed || _ended) return;
    final attempt = ++_attempt;
    _stop();
    _failed = false;
    _connection = TrackingConnection.connecting;
    _update();
    try {
      await source.retry();
    } catch (_) {
      if (attempt == _attempt && !_disposed) _fail();
      return;
    }
    // A later retry, or disposal, takes over.
    if (attempt == _attempt && !_disposed) _listen();
  }

  bool get _ended => _state.phase == TrackingPhase.ended;

  void _listen() {
    _ticker = Timer.periodic(tick, (_) => _update());
    if (_snapshot == null) {
      _timeout = Timer(loadTimeout, () {
        if (_snapshot == null) _fail();
      });
    }
    try {
      _subscription = source.watch().listen(
        _onUpdate,
        onError: (Object _) => _fail(),
        onDone: _fail,
      );
    } catch (_) {
      _fail();
    }
  }

  void _stop() {
    _ticker?.cancel();
    _timeout?.cancel();
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  void _fail() {
    if (_disposed) return;
    _failed = true;
    _update();
  }

  void _onUpdate(TrackingUpdate update) {
    if (_disposed || _ended) return;
    _connection = update.connection;
    final next = update.snapshot;
    if (next != null && next.home.isValid) {
      _snapshot = _merge(_snapshot, next);
      _failed = false;
      _timeout?.cancel();
      _fix.value = _snapshot!.fix;
    }
    _update();
    // Nothing more can happen to a finished visit.
    if (_ended) _stop();
  }

  /// Keeps the last good position of the same assignment when the new one is missing, invalid or
  /// older than it.
  static TrackingSnapshot _merge(
    TrackingSnapshot? previous,
    TrackingSnapshot next,
  ) {
    final kept = previous?.assignmentId == next.assignmentId
        ? previous?.fix
        : null;
    final fix = next.fix;
    final route = next.route?.isValid ?? false ? next.route : null;
    if (fix == null) return next.withPosition(kept, null);
    final rejected =
        !fix.position.isValid ||
        (kept != null && fix.recordedAt.isBefore(kept.recordedAt));
    if (rejected) {
      return next.withPosition(kept, kept == null ? null : previous?.route);
    }
    return next.withPosition(fix, route);
  }

  void _update() {
    if (_disposed) return;
    final next = TrackingViewState.derive(
      snapshot: _snapshot,
      connection: _connection,
      failed: _failed,
      now: _clock(),
      freshness: freshness,
    );
    if (next == _state) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _stop();
    _fix.dispose();
    super.dispose();
  }
}
