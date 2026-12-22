import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

/// A pin on the map. Immutable: change one by putting a new value with the same [id].
@immutable
class MapsMarker {
  const MapsMarker({
    required this.id,
    required this.position,
    this.title,
    this.snippet,
    this.draggable = false,
    this.hue,
    this.icon,
    this.onTap,
    this.onDragEnd,
  });

  final String id;
  final LatLng position;
  final String? title;
  final String? snippet;
  final bool draggable;

  /// Colour of the default pin, 0 to 360. Ignored when [icon] is given.
  final double? hue;
  final gm.BitmapDescriptor? icon;
  final VoidCallback? onTap;
  final ValueChanged<LatLng>? onDragEnd;

  gm.Marker toGoogle() => gm.Marker(
    markerId: gm.MarkerId(id),
    position: gm.LatLng(position.latitude, position.longitude),
    draggable: draggable,
    infoWindow: title == null
        ? gm.InfoWindow.noText
        : gm.InfoWindow(title: title, snippet: snippet),
    icon:
        icon ??
        (hue == null
            ? gm.BitmapDescriptor.defaultMarker
            : gm.BitmapDescriptor.defaultMarkerWithHue(hue!)),
    onTap: onTap,
    onDragEnd: onDragEnd == null
        ? null
        : (p) => onDragEnd!(LatLng(p.latitude, p.longitude)),
  );

  @override
  bool operator ==(Object other) =>
      other is MapsMarker &&
      other.id == id &&
      other.position == position &&
      other.title == title &&
      other.snippet == snippet &&
      other.draggable == draggable &&
      other.hue == hue &&
      other.icon == icon &&
      other.onTap == onTap &&
      other.onDragEnd == onDragEnd;

  @override
  int get hashCode =>
      Object.hash(id, position, title, snippet, draggable, hue, icon);
}

/// The markers of one map. Listeners are told only when something really changed.
class MarkerController extends ChangeNotifier {
  MarkerController([Iterable<MapsMarker> initial = const []]) {
    for (final marker in initial) {
      if (marker.position.isValid) _markers[marker.id] = marker;
    }
  }

  final Map<String, MapsMarker> _markers = {};

  Iterable<MapsMarker> get markers => _markers.values;
  MapsMarker? operator [](String id) => _markers[id];

  /// Adds the marker, or replaces the one with the same id. Invalid positions are ignored.
  void put(MapsMarker marker) {
    if (!marker.position.isValid || _markers[marker.id] == marker) return;
    _markers[marker.id] = marker;
    notifyListeners();
  }

  void remove(String id) {
    if (_markers.remove(id) != null) notifyListeners();
  }

  /// Makes the set exactly [next], notifying once.
  void replaceAll(Iterable<MapsMarker> next) {
    final wanted = {
      for (final m in next)
        if (m.position.isValid) m.id: m,
    };
    if (mapEquals(wanted, _markers)) return;
    _markers
      ..clear()
      ..addAll(wanted);
    notifyListeners();
  }

  void clear() => replaceAll(const []);
}
