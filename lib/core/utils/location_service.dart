import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';

import '../models/models.dart';

/// Lightweight device location & Nominatim reverse-geocoding helper.
///
/// Fails gracefully (returns `null`) when location services or permissions are
/// unavailable, offline, or running in a headless test environment.
class LocationService {
  LocationService._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 6),
      headers: const {'User-Agent': 'DaeriJournalApp/1.0 (personal diary)'},
    ),
  );

  /// Attempts to read the device's current coordinates and reverse-geocode
  /// them into a human-friendly [LocationAttachment].
  static Future<LocationAttachment?> tryDetectCurrentLocation({
    bool requestPermission = true,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 6),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) return null;

      return await _reverseGeocode(pos.latitude, pos.longitude);
    } catch (_) {
      return null;
    }
  }

  static Future<LocationAttachment> _reverseGeocode(
    double lat,
    double lng,
  ) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': lat,
          'lon': lng,
          'zoom': 16,
          'addressdetails': 1,
        },
      );
      final data = res.data;
      if (data != null) {
        final addr = data['address'] is Map
            ? Map<String, dynamic>.from(data['address'] as Map)
            : const <String, dynamic>{};
        final rawName = (data['name'] ?? '').toString().trim();
        final area =
            (addr['neighbourhood'] ??
                    addr['suburb'] ??
                    addr['village'] ??
                    addr['town'] ??
                    addr['city_district'] ??
                    addr['city'] ??
                    '')
                .toString()
                .trim();
        final city =
            (addr['city'] ??
                    addr['town'] ??
                    addr['county'] ??
                    addr['state'] ??
                    '')
                .toString()
                .trim();

        final name = rawName.isNotEmpty
            ? rawName
            : (area.isNotEmpty ? area : 'current location');
        final addressParts = <String>[
          if (area.isNotEmpty && area.toLowerCase() != name.toLowerCase()) area,
          if (city.isNotEmpty && city.toLowerCase() != name.toLowerCase()) city,
        ];
        final address = addressParts.isNotEmpty
            ? addressParts.join(', ')
            : (data['display_name'] ?? '').toString().trim();

        return LocationAttachment(
          name: name.toLowerCase(),
          address: address.isEmpty ? null : address.toLowerCase(),
          lat: lat,
          lng: lng,
        );
      }
    } catch (_) {
      // Fallback to raw coordinates label if offline / rate-limited.
    }
    return LocationAttachment(
      name: 'current location',
      lat: lat,
      lng: lng,
    );
  }
}
