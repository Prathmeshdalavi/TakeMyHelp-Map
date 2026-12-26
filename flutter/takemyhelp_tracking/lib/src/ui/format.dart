/// Minutes are rounded up, so that an arrival is never promised early.
String formatArrival(Duration time) {
  final minutes = (time.inSeconds / 60).ceil().clamp(1, 1 << 31);
  if (minutes < 60) return '$minutes min';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60} h' : '${minutes ~/ 60} h $rest min';
}

/// Rounded up: to 10 m below a kilometre, to 100 m above.
String formatDistance(int meters) {
  if (meters <= 990) return '${(meters / 10).ceil() * 10} m';
  return '${((meters / 100).ceil() / 10).toStringAsFixed(1)} km';
}

String formatAge(int minutes, {required bool live}) {
  final verb = live ? 'Updated' : 'Last seen';
  if (minutes < 1) return live ? 'Updated just now' : 'Last seen just now';
  if (minutes < 60) return '$verb $minutes min ago';
  return '$verb over an hour ago';
}
