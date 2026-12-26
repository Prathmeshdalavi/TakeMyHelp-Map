import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_tracking/takemyhelp_tracking.dart';

import 'mock/mock_tracking_source.dart';

/// Pick a scenario. Everything shown is SAMPLE data.
void main() => runApp(
  MaterialApp(
    title: 'Tracking example',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF6200)),
    ),
    home: const _Scenarios(),
  ),
);

class _Scenarios extends StatelessWidget {
  const _Scenarios();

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
    // A fixed sample point; the example asks for no permission.
    locate: () async => const LatLng(19.0755, 72.8775),
  );
}
