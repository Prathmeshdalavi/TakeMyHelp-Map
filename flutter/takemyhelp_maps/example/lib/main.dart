import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_maps/takemyhelp_maps.dart';

void main() => runApp(const ExampleApp());

/// SAMPLE host: answers from memory. It has no backend, account or token.
class SampleHost implements MapsHostApi {
  const SampleHost();

  @override
  Future<Object?> get(String path, {Map<String, Object>? query}) async => {
    'serviceable': (query?['latitude'] as double? ?? 0) > 19,
  };
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: ThemeData(colorSchemeSeed: const Color(0xFFFF7900)),
    home: Scaffold(
      appBar: AppBar(title: const Text('Maps example (sample data)')),
      body: SafeArea(
        child: TmhLocationPicker(host: const SampleHost(), onChanged: (_) {}),
      ),
    ),
  );
}
