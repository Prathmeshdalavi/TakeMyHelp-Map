import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

import '../data/location.dart';
import '../data/tracking_models.dart';
import '../data/tracking_source.dart';
import '../map/camera.dart';
import '../map/google_map_surface.dart';
import '../map/map_surface.dart';
import '../map/marker_motion.dart';
import '../state/freshness.dart';
import '../state/tracking_controller.dart';
import '../state/view_state.dart';
import '../theme/tracking_theme.dart';
import 'helper_sheet.dart';
import 'motion.dart';
import 'parts.dart';
import 'status_card.dart';

/// The full-screen tracking experience. The app supplies the data and what the buttons do.
///
/// A button whose callback is null is not shown. The screen never holds a phone number or a token.
class TrackingScreen extends StatefulWidget {
  const TrackingScreen({
    super.key,
    required this.source,
    this.onBack,
    this.onHelp,
    this.onCallHelper,
    this.onViewBooking,
    this.locate,
    this.onOpenSettings,
    this.onOpenLocationSettings,
    this.theme = const TrackingTheme.takeMyHelp(),
    this.freshness = const FreshnessPolicy(),
    this.loadTimeout = const Duration(seconds: 15),
    this.mapBuilder = googleTrackingMap,
    this.clock = DateTime.now,
  });

  /// The screen does not dispose it.
  final TrackingSource source;
  final VoidCallback? onBack;
  final VoidCallback? onHelp;
  final VoidCallback? onCallHelper;
  final VoidCallback? onViewBooking;

  /// Reads the customer's own position, asking for permission if needed. Throws
  /// [TrackingLocationException].
  final Future<LatLng> Function()? locate;

  /// Opens the app's permission settings.
  final VoidCallback? onOpenSettings;

  /// Opens the phone's location switch.
  final VoidCallback? onOpenLocationSettings;
  final TrackingTheme theme;
  final FreshnessPolicy freshness;
  final Duration loadTimeout;
  final TrackingMapBuilder mapBuilder;
  final DateTime Function() clock;

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  late TrackingController _controller;
  late final _camera = TrackingCamera(clock: widget.clock);
  final _sheet = DraggableScrollableController();
  final _sheetSize = ValueNotifier<double>(0);
  Timer? _mapTimer;
  int _mapAttempt = 0;
  bool _mapReady = false;
  bool _mapFailed = false;
  bool _locating = false;
  bool _located = false;

  TrackingTheme get theme => widget.theme;

  @override
  void initState() {
    super.initState();
    _controller = _create();
    _startMapTimer();
  }

  TrackingController _create() => TrackingController(
    widget.source,
    freshness: widget.freshness,
    loadTimeout: widget.loadTimeout,
    clock: widget.clock,
  )..start();

  @override
  void didUpdateWidget(TrackingScreen old) {
    super.didUpdateWidget(old);
    if (old.source != widget.source) {
      _controller.dispose();
      _controller = _create();
      _camera.showRoute();
    }
  }

  @override
  void dispose() {
    _mapTimer?.cancel();
    _controller.dispose();
    _camera.dispose();
    _sheet.dispose();
    _sheetSize.dispose();
    super.dispose();
  }

  // The time runs only once there is something to show: the map waits for the home position.
  void _startMapTimer() {
    _mapTimer?.cancel();
    void begin() {
      if (_controller.state.snapshot == null || _mapReady) return;
      _controller.removeListener(begin);
      _mapTimer = Timer(widget.loadTimeout, () {
        if (mounted && !_mapReady) setState(() => _mapFailed = true);
      });
    }

    _controller.addListener(begin);
    begin();
  }

  void _onMapReady(TrackingMapDriver driver) {
    _mapReady = true;
    _mapTimer?.cancel();
    _camera.attach(driver);
  }

  void _retryMap() {
    setState(() {
      _mapFailed = false;
      _mapReady = false;
      _mapAttempt++;
    });
    _camera.detach();
    _startMapTimer();
  }

  Future<void> _findMe() async {
    final locate = widget.locate!;
    setState(() => _locating = true);
    try {
      final here = await locate();
      if (!mounted) return;
      setState(() => _located = true);
      _camera.lookAt(here);
    } on TrackingLocationException catch (e) {
      if (mounted) _explain(e.problem);
    } catch (_) {
      if (mounted) _explain(TrackingLocationProblem.unavailable);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _explain(TrackingLocationProblem problem) {
    final (message, action, open) = switch (problem) {
      TrackingLocationProblem.denied => (
        'Allow location to see yourself on the map. Tracking works without it.',
        null,
        null,
      ),
      TrackingLocationProblem.blocked => (
        'Location is blocked for TakeMyHelp. Tracking still works without it.',
        'Open settings',
        widget.onOpenSettings,
      ),
      TrackingLocationProblem.serviceOff => (
        "Your phone's location is turned off. Tracking still works without it.",
        'Turn on location',
        widget.onOpenLocationSettings,
      ),
      TrackingLocationProblem.unavailable => (
        "We couldn't find your location. Tracking still works without it.",
        null,
        null,
      ),
    };
    showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: theme.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Show where you are',
                style: TextStyle(
                  color: theme.ink,
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                message,
                style: TextStyle(
                  color: theme.inkMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: theme.ink,
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () => Navigator.of(sheet).pop(),
                      child: const Text('Not now'),
                    ),
                    if (action != null && open != null)
                      PrimaryButton(
                        theme: theme,
                        label: action,
                        onPressed: () {
                          Navigator.of(sheet).pop();
                          open();
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFECECEC),
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => LayoutBuilder(builder: _layout),
    ),
  );

  Widget _layout(BuildContext context, BoxConstraints box) {
    final state = _controller.state;
    final media = MediaQuery.of(context);
    final safe = media.padding;
    final height = box.maxHeight;
    final textScale = media.textScaler.scale(14) / 14;

    if (state.phase == TrackingPhase.ended) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: transition(context),
        builder: (context, opacity, child) =>
            Opacity(opacity: opacity, child: child),
        child: _ended(state),
      );
    }

    final landscape = box.maxWidth > height;
    final expanded = landscape ? 0.6 : 0.7;
    final collapsedHeight =
        HelperSheet.collapsedHeight * textScale.clamp(1.0, 1.6) + safe.bottom;
    final collapsed = math.min(collapsedHeight / height, expanded - 0.05);
    // The covered part of the map. It does not follow the sheet, so dragging cannot move the camera.
    final padding = EdgeInsets.only(
      top: safe.top + 64 + 100 * textScale.clamp(1.0, 2.0),
      bottom: collapsed * height,
    );
    final canCall = widget.onCallHelper != null;

    final offline =
        state.phase == TrackingPhase.networkLost && state.snapshot != null;
    final banner = FadeSwitch(
      from: const Offset(0, -0.3),
      alignment: Alignment.topCenter,
      child: offline
          ? _OfflineBanner(
              key: const ValueKey('offline'),
              theme: theme,
              reconnecting: state.reconnecting,
            )
          : const SizedBox.shrink(),
    );
    // As drawn, the banner lies between the two buttons, over the top of the card. With large text
    // it would hide the headline, so it takes its own space instead.
    final bannerOverlaps = textScale <= 1.15;

    return Stack(
      children: [
        Positioned.fill(child: RepaintBoundary(child: _map(state, padding))),
        Positioned.fill(
          child: FadeSwitch(
            fit: StackFit.expand,
            child: _mapFailed
                ? KeyedSubtree(
                    key: const ValueKey('failed'),
                    child: _mapError(padding),
                  )
                : !_mapReady && state.snapshot != null
                ? const IgnorePointer(
                    key: ValueKey('loading'),
                    child: Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Loading map',
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        _controls(state, height, collapsed),
        Positioned(
          left: 4,
          right: 4,
          top: safe.top + 4,
          child: RepaintBoundary(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (widget.onBack != null) _back(),
                    const Spacer(),
                    if (widget.onHelp != null)
                      RoundButton(
                        theme: theme,
                        icon: Icons.question_mark,
                        label: 'Help',
                        onPressed: widget.onHelp!,
                      ),
                  ],
                ),
                if (!bannerOverlaps && offline)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: banner,
                  ),
                const SizedBox(height: 4),
                // Very large text may not fit above the sheet, so the card can scroll.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(
                        96,
                        height * (1 - collapsed) - safe.top - 72,
                      ),
                    ),
                    child: SingleChildScrollView(
                      clipBehavior: Clip.none,
                      child: _card(context, state, canCall),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (bannerOverlaps)
          Positioned(left: 56, right: 56, top: safe.top + 12, child: banner),
        NotificationListener<DraggableScrollableNotification>(
          onNotification: (n) {
            _sheetSize.value = n.extent;
            return false;
          },
          child: RepaintBoundary(
            child: HelperSheet(
              theme: theme,
              controller: _sheet,
              collapsed: collapsed,
              expanded: expanded,
              snapshot: state.snapshot,
              onCall: widget.onCallHelper,
              onHelp: widget.onHelp,
            ),
          ),
        ),
      ],
    );
  }

  /// Fades between kinds of card and eases to each one's height. Numbers change in place.
  Widget _card(BuildContext context, TrackingViewState state, bool canCall) {
    final card = FadeSwitch(
      alignment: Alignment.topCenter,
      child: KeyedSubtree(
        key: ValueKey((state.phase, state.snapshot == null)),
        child: StatusCard(
          theme: theme,
          state: state,
          canCall: canCall,
          onRetry: _controller.retry,
          onViewBooking: widget.onViewBooking,
        ),
      ),
    );
    final time = transition(context);
    // AnimatedSize cannot run with no duration.
    if (time == Duration.zero) return card;
    return AnimatedSize(
      duration: time,
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      child: card,
    );
  }

  Widget _map(TrackingViewState state, EdgeInsets padding) => Listener(
    // The plugin does not say who moved the camera, so a touch on the map is what counts.
    onPointerDown: (_) => _camera.release(),
    child: ValueListenableBuilder<HelperFix?>(
      valueListenable: _controller.helperFix,
      builder: (context, fix, _) {
        final snapshot = state.snapshot;
        final shown = state.marker == HelperMarkerStyle.hidden ? null : fix;
        final route = state.showRoute
            ? snapshot!.route!.path
            : const <LatLng>[];
        if (snapshot != null) {
          // The camera judges by where the helper is going, not by each step of the glide.
          _camera.offer(
            '${snapshot.assignmentId}/${shown != null}/${route.isNotEmpty}',
            [snapshot.home, ?shown?.position, ...route],
          );
        }
        return TweenAnimationBuilder<double>(
          tween: Tween(
            end: switch (state.marker) {
              HelperMarkerStyle.hidden => 0,
              HelperMarkerStyle.faded => 0.4,
              _ => 1,
            },
          ),
          duration: transition(context),
          builder: (context, opacity, _) => MovingMarker(
            fix: shown,
            route: route,
            assignmentId: snapshot?.assignmentId,
            glide:
                state.marker == HelperMarkerStyle.live &&
                !MediaQuery.disableAnimationsOf(context),
            staleAfter: widget.freshness.staleAfter,
            builder: (context, pose) => KeyedSubtree(
              key: ValueKey(_mapAttempt),
              child: widget.mapBuilder(
                context,
                TrackingMapData(
                  home: snapshot?.home,
                  helper: pose?.position,
                  heading: pose?.heading ?? 0,
                  helperStyle: state.marker,
                  helperOpacity: opacity,
                  route: pose?.joinedTo(route) ?? route,
                  routeDimmed: state.routeDimmed,
                  showMyLocation: _located,
                  padding: padding,
                  theme: theme,
                ),
                _onMapReady,
              ),
            ),
          ),
        );
      },
    ),
  );

  /// Zoom, my location and "Show route", riding above the sheet and hidden when there is no room.
  Widget _controls(TrackingViewState state, double height, double collapsed) =>
      ValueListenableBuilder<double>(
        valueListenable: _sheetSize,
        builder: (context, size, _) {
          final sheetHeight = math.max(size, collapsed) * height;
          final buttons = widget.locate == null ? 2 : 3;
          final room = height - sheetHeight - 12;
          final fits = room - buttons * 48 > height * 0.25;
          final shown = fits && state.snapshot != null && !_mapFailed;
          return Positioned(
            left: 12,
            right: 8,
            bottom: sheetHeight + 20,
            child: RepaintBoundary(
              child: FadeSwitch(
                alignment: Alignment.bottomCenter,
                child: !shown
                    ? const SizedBox(width: double.infinity)
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          ListenableBuilder(
                            listenable: _camera,
                            builder: (context, _) => FadeSwitch(
                              alignment: Alignment.bottomLeft,
                              child: _camera.mode == CameraMode.free
                                  ? _ShowRoute(
                                      key: const ValueKey('route'),
                                      theme: theme,
                                      onPressed: _camera.showRoute,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ),
                          const Spacer(),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RoundButton(
                                theme: theme,
                                icon: Icons.add,
                                label: 'Zoom in',
                                onPressed: _camera.zoomIn,
                              ),
                              RoundButton(
                                theme: theme,
                                icon: Icons.remove,
                                label: 'Zoom out',
                                onPressed: _camera.zoomOut,
                              ),
                              if (widget.locate != null)
                                const SizedBox(height: 6),
                              if (widget.locate != null)
                                RoundButton(
                                  theme: theme,
                                  icon: Icons.adjust,
                                  label: 'My location',
                                  busy: _locating,
                                  onPressed: _findMe,
                                ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          );
        },
      );

  Widget _back() => RoundButton(
    theme: theme,
    icon: Icons.chevron_left,
    label: 'Back',
    onPressed: widget.onBack!,
  );

  Widget _mapError(EdgeInsets padding) => ColoredBox(
    color: const Color(0xFFECECEC),
    child: Padding(
      padding: padding,
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'The map could not load',
                style: TextStyle(color: theme.ink),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: theme.ink),
                onPressed: _retryMap,
                child: const Text('Reload map'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _ended(TrackingViewState state) {
    final cancelled = state.snapshot!.stage == TrackingStage.cancelled;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: TrackingCard(
            theme: theme,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  cancelled
                      ? Icons.cancel_outlined
                      : Icons.check_circle_outline,
                  size: 48,
                  color: theme.primary,
                ),
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  header: true,
                  child: Text(
                    cancelled ? 'Booking cancelled' : 'Visit completed',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.onBack != null) ...[
                  const SizedBox(height: 16),
                  PrimaryButton(
                    theme: theme,
                    label: 'Back',
                    onPressed: widget.onBack!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShowRoute extends StatelessWidget {
  const _ShowRoute({super.key, required this.theme, required this.onPressed});

  final TrackingTheme theme;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    child: Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [TrackingCard.shadow(theme)],
            ),
            child: Material(
              color: theme.surface,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: onPressed,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Text(
                    'Show route',
                    style: TextStyle(
                      color: theme.ink,
                      fontSize: 14,
                      height: 1.4,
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
  );
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({
    super.key,
    required this.theme,
    required this.reconnecting,
  });

  final TrackingTheme theme;
  final bool reconnecting;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.ink,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reconnecting) ...[
            SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.surface,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              "You're offline. Showing the last update.",
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.surface, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    ),
  );
}
