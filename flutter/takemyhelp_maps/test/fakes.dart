import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_maps/takemyhelp_maps.dart';

class FakeHost implements MapsHostApi {
  FakeHost([this.answer]);

  Future<Object?> Function(LatLng at)? answer;
  final List<(String, Map<String, Object>?)> calls = [];

  @override
  Future<Object?> get(String path, {Map<String, Object>? query}) {
    calls.add((path, query));
    final at = LatLng(
      query!['latitude']! as double,
      query['longitude']! as double,
    );
    return answer?.call(at) ?? Future.value({'serviceable': true});
  }
}

class FakeDriver implements CameraDriver {
  final List<gm.CameraUpdate> updates = [];

  @override
  Future<void> animate(gm.CameraUpdate update) async => updates.add(update);
}

/// Stands in for the native map: keeps the latest config so a test can tap, drag and finish loading.
class FakeSurface {
  MapSurfaceConfig? config;
  final FakeDriver driver = FakeDriver();
  int builds = 0;

  Widget build(BuildContext context, MapSurfaceConfig next) {
    builds++;
    config = next;
    return const ColoredBox(color: Colors.grey);
  }

  void ready() => config!.onReady(driver);
  void tap(LatLng at) => config!.onTap!(at);
  gm.Marker get marker => config!.markers.single;
}

Widget app(Widget child) => MaterialApp(
  home: Scaffold(body: SizedBox(width: 400, height: 700, child: child)),
);
