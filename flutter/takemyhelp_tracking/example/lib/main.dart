import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'mock/mock_tracking_source.dart';

/// Settings for trying the screen on one device without changing the device's own.
final _textScale = ValueNotifier<double?>(null);
final _orientation = ValueNotifier<Orientation?>(null);
bool _brokenMap = false;

/// Pick a scenario. Everything shown is SAMPLE data.
void main() => runApp(
  MaterialApp(
    title: 'Tracking example',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF6200)),
    ),
    builder: (context, child) => ValueListenableBuilder(
      valueListenable: _textScale,
      builder: (context, scale, _) => scale == null
          ? child!
          : MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
    ),
    home: const _Scenarios(),
  ),
);

class _Scenarios extends StatefulWidget {
  const _Scenarios();

  @override
  State<_Scenarios> createState() => _ScenariosState();
}

class _ScenariosState extends State<_Scenarios> {
  void _turn(Orientation? to) {
    _orientation.value = to;
    SystemChrome.setPreferredOrientations(switch (to) {
      Orientation.portrait => [DeviceOrientation.portraitUp],
      Orientation.landscape => [DeviceOrientation.landscapeLeft],
      null => [],
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sample scenarios')),
    body: ListView(
      children: [
        for (final scenario in MockScenario.values)
          ListTile(
            title: Text(scenario.name),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => _Demo(scenario))),
          ),
        const Divider(),
        ListTile(
          title: Text('Text size: ${_textScale.value ?? 'device'}'),
          onTap: () => setState(() {
            _textScale.value = switch (_textScale.value) {
              null => 1.3,
              1.3 => 2.0,
              _ => null,
            };
          }),
        ),
        ListTile(
          title: Text('Orientation: ${_orientation.value?.name ?? 'device'}'),
          onTap: () => _turn(switch (_orientation.value) {
            null => Orientation.portrait,
            Orientation.portrait => Orientation.landscape,
            Orientation.landscape => null,
          }),
        ),
        SwitchListTile(
          title: const Text('Map that never loads'),
          value: _brokenMap,
          onChanged: (value) => setState(() => _brokenMap = value),
        ),
      ],
    ),
  );
}

class _Demo extends StatefulWidget {
  const _Demo(this.scenario);

  final MockScenario scenario;

  @override
  State<_Demo> createState() => _DemoState();
}

class _DemoState extends State<_Demo> {
  late final _source = MockTrackingSource(widget.scenario);

  @override
  void dispose() {
    _source.dispose();
    super.dispose();
  }

  void _say(String what) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Sample: $what')));

  @override
  Widget build(BuildContext context) => TrackingScreen(
    source: _source,
    onBack: () => Navigator.of(context).pop(),
    onHelp: () => _say('help'),
    onCallHelper: () => _say('call'),
    onViewBooking: () => _say('view booking'),
    // The device's real position, shown on the device only and sent nowhere by this example.
    locate: _locate,
    onOpenSettings: Geolocator.openAppSettings,
    onOpenLocationSettings: Geolocator.openLocationSettings,
    mapBuilder: _brokenMap
        ? (context, data, onReady) => const SizedBox.expand()
        : googleTrackingMap,
  );
}

Future<LatLng> _locate() async {
  Never fail(TrackingLocationProblem problem) =>
      throw TrackingLocationException(problem);
  if (!await Geolocator.isLocationServiceEnabled()) {
    fail(TrackingLocationProblem.serviceOff);
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    fail(TrackingLocationProblem.denied);
  }
  if (permission == LocationPermission.deniedForever) {
    fail(TrackingLocationProblem.blocked);
  }
  try {
    final at = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        timeLimit: Duration(seconds: 10),
      ),
    );
    return LatLng(at.latitude, at.longitude);
  } catch (_) {
    fail(TrackingLocationProblem.unavailable);
  }
}
