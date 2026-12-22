import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_maps/takemyhelp_maps.dart';

import 'fakes.dart';

void main() {
  const a = MapsMarker(id: 'a', position: LatLng(19, 72), title: 'A');
  const b = MapsMarker(id: 'b', position: LatLng(18, 73), hue: 30);

  test('adds, updates and removes, notifying only on real changes', () {
    final markers = MarkerController([a]);
    var changes = 0;
    markers.addListener(() => changes++);

    markers.put(a);
    markers.remove('missing');
    markers.replaceAll([a]);
    expect(changes, 0);

    markers.put(b);
    markers.put(const MapsMarker(id: 'a', position: LatLng(19.5, 72)));
    expect(markers.markers, hasLength(2));
    expect(markers['a']!.position, const LatLng(19.5, 72));
    markers.put(const MapsMarker(id: 'bad', position: LatLng(200, 0)));
    markers.remove('b');
    markers.clear();
    expect(markers.markers, isEmpty);
    expect(changes, 4);
  });

  test('converts to a native marker and reports drags in host coordinates', () {
    LatLng? dropped;
    final native = MapsMarker(
      id: 'd',
      position: const LatLng(19, 72),
      draggable: true,
      onDragEnd: (p) => dropped = p,
    ).toGoogle();
    expect(native.markerId.value, 'd');
    expect(native.draggable, isTrue);
    native.onDragEnd!(native.position);
    expect(dropped, const LatLng(19, 72));
  });

  test('a move asked for before the map exists happens when it does', () async {
    final camera = MapsCameraController();
    await camera.moveTo(const LatLng(18, 73));
    final driver = FakeDriver();
    camera.attach(driver, center: const LatLng(19, 72), zoom: 14);
    expect(driver.updates, hasLength(1));
  });

  test('camera does nothing when unattached, unchanged or invalid', () async {
    final camera = MapsCameraController();
    await camera.moveTo(const LatLng(19, 72));
    await camera.zoomIn();

    final driver = FakeDriver();
    camera.attach(driver, center: const LatLng(19, 72), zoom: 14);
    await camera.moveTo(const LatLng(19, 72));
    await camera.moveTo(const LatLng(19, 72), zoom: 14);
    await camera.moveTo(const LatLng(200, 0));
    await camera.fit(const []);
    expect(driver.updates, isEmpty);

    await camera.moveTo(const LatLng(19, 72), zoom: 17);
    await camera.moveTo(const LatLng(20, 72));
    await camera.zoomIn();
    await camera.zoomOut();
    await camera.fit(const [LatLng(19, 72), LatLng(20, 73)]);
    expect(driver.updates, hasLength(5));

    camera.detach();
    await camera.zoomIn();
    expect(driver.updates, hasLength(5));
  });
}
