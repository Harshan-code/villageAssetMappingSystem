import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Village centre used as a graceful fallback when browser geolocation is
/// unavailable (e.g. non-HTTPS preview or denied permission).
const LatLng villageCenter = LatLng(12.2958, 76.6394);

class LocationResult {
  const LocationResult({
    required this.position,
    required this.isFallback,
    this.message,
  });

  final LatLng position;
  final bool isFallback;
  final String? message;
}

class LocationService {
  const LocationService._();

  static Future<LocationResult> currentPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          position: villageCenter,
          isFallback: true,
          message: 'Location services are off — using village centre.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const LocationResult(
          position: villageCenter,
          isFallback: true,
          message: 'Location permission denied — using village centre.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      return LocationResult(
        position: LatLng(position.latitude, position.longitude),
        isFallback: false,
      );
    } catch (_) {
      return const LocationResult(
        position: villageCenter,
        isFallback: true,
        message: 'GPS unavailable in this browser — using village centre.',
      );
    }
  }

  /// Haversine distance in metres.
  static double distanceInMeters(LatLng a, LatLng b) {
    const distance = Distance();
    return distance.as(LengthUnit.Meter, a, b);
  }
}
