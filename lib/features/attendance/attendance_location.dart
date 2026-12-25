import 'package:geolocator/geolocator.dart';

/// The device's position, or null when location is off / denied / too slow. Never throws.
Future<Position?> bestEffortPosition({
  Duration limit = const Duration(seconds: 12),
}) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever)
      return null;
    return await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: limit,
      ),
    );
  } catch (_) {
    return null;
  }
}

/// The fix the selfie screen already read while the camera was open, so the punch does not make the person wait for it twice.
/// Used only when it is this fresh; cleared once taken.
({Position position, DateTime at})? _fromCameraScreen;

void rememberCameraScreenFix(Position p) =>
    _fromCameraScreen = (position: p, at: DateTime.now());

Position? takeCameraScreenFix({Duration maxAge = const Duration(minutes: 2)}) {
  final f = _fromCameraScreen;
  _fromCameraScreen = null;
  if (f == null || DateTime.now().difference(f.at) > maxAge) return null;
  return f.position;
}
