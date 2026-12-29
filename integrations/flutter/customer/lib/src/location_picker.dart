import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:takemyhelp_maps_core/takemyhelp_maps_core.dart';

import 'search_radius.dart';

/// Full-bleed map with a fixed centre pin: the user pans the map to choose a location.
///
/// Reverse geocoding and booking steps belong to the host app, which receives the chosen
/// coordinates through [onConfirm].
class CustomerLocationPicker extends StatefulWidget {
  const CustomerLocationPicker({
    super.key,
    required this.initialTarget,
    required this.onConfirm,
    this.onLocationChanged,
    this.radiusKm = defaultRadiusKm,
    this.confirmLabel = 'Confirm location',
    this.myLocationEnabled = false,
  });

  final LatLng initialTarget;
  final void Function(LatLng location) onConfirm;
  final void Function(LatLng location)? onLocationChanged;
  final double radiusKm;
  final String confirmLabel;
  final bool myLocationEnabled;

  @override
  State<CustomerLocationPicker> createState() => _CustomerLocationPickerState();
}

class _CustomerLocationPickerState extends State<CustomerLocationPicker> {
  late LatLng _center = widget.initialTarget;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Stack(
      children: [
        TmhMapView(
          initialTarget: widget.initialTarget,
          myLocationEnabled: widget.myLocationEnabled,
          circles: {searchRadiusCircle(_center, radiusKm: widget.radiusKm)},
          onCameraIdle: (center, _) {
            if (!isValidCoordinate(center.latitude, center.longitude)) return;
            setState(() => _center = center);
            widget.onLocationChanged?.call(center);
          },
        ),
        const IgnorePointer(
          child: Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 36),
              child: Icon(Icons.location_pin, size: 44, color: Color(0xFFFF7900)),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16 + bottom,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF7900),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () => widget.onConfirm(_center),
            child: Text(widget.confirmLabel),
          ),
        ),
      ],
    );
  }
}
