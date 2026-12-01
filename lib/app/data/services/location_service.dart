import 'package:dio/dio.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationResult {
  const LocationResult({
    required this.city,
    required this.country,
    this.countryCode = '',
    this.latitude,
    this.longitude,
  });

  final String city;
  final String country;
  final String countryCode;
  final double? latitude;
  final double? longitude;
}

class LocationSuggestion {
  const LocationSuggestion({
    required this.city,
    required this.country,
    this.state = '',
    this.countryCode = '',
    this.latitude,
    this.longitude,
  });

  final String city;
  final String country;
  final String state;
  final String countryCode;
  final double? latitude;
  final double? longitude;

  String get displayLabel {
    final parts = <String>[
      city,
      if (state.isNotEmpty && state.toLowerCase() != city.toLowerCase()) state,
      country,
    ].where((part) => part.isNotEmpty);
    return parts.join(', ');
  }
}

class LocationException implements Exception {
  const LocationException(
    this.message, {
    this.isPermissionDeniedForever = false,
    this.isServiceDisabled = false,
  });

  final String message;
  final bool isPermissionDeniedForever;
  final bool isServiceDisabled;

  @override
  String toString() => message;
}

/// Hybrid location service combining device GPS + reverse geocoding with
/// online city/country search suggestions and graceful manual fallback.
class LocationService {
  LocationService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 6),
                headers: const {
                  'User-Agent': 'SwapistryApp/1.0 (Flutter)',
                  'Accept-Language': 'en',
                },
              ),
            );

  final Dio _dio;

  Future<LocationResult> detectCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException(
        'Location services are turned off. Enable GPS or enter your city and country manually.',
        isServiceDisabled: true,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw const LocationException(
        'Location permission was denied. You can still type your city and country manually.',
      );
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Location permission is permanently denied. Enable it in app settings or type your city and country manually.',
        isPermissionDeniedForever: true,
      );
    }

    final Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (_) {
      throw const LocationException(
        'Unable to acquire your current GPS position. Please try again or enter your city and country manually.',
      );
    }

    final resolved = await _reverseGeocode(
      position.latitude,
      position.longitude,
    );
    if (resolved == null || (resolved.city.isEmpty && resolved.country.isEmpty)) {
      throw const LocationException(
        'Location detected, but we could not resolve your city and country. Please enter them manually.',
      );
    }

    return resolved;
  }

  Future<LocationResult?> _reverseGeocode(double lat, double lng) async {
    try {
      final geocoding = Geocoding();
      final placemarks = await geocoding.placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final city = _firstNonEmpty([
          place.locality,
          place.subAdministrativeArea,
          place.administrativeArea,
        ]);
        final country = (place.country ?? '').trim();
        final countryCode = (place.isoCountryCode ?? '').trim().toUpperCase();

        if (city.isNotEmpty || country.isNotEmpty) {
          return LocationResult(
            city: city,
            country: country,
            countryCode: countryCode,
            latitude: lat,
            longitude: lng,
          );
        }
      }
    } catch (_) {
      // Fall back to HTTP reverse geocoding when platform geocoder fails or is unsupported.
    }

    return _reverseGeocodeViaNominatim(lat, lng);
  }

  Future<LocationResult?> _reverseGeocodeViaNominatim(
    double lat,
    double lng,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': lat,
          'lon': lng,
          'zoom': 10,
          'addressdetails': 1,
        },
      );

      final address = response.data?['address'];
      if (address is! Map<String, dynamic>) return null;

      final parsed = parseNominatimAddress(address);
      if (parsed.city.isEmpty && parsed.country.isEmpty) return null;

      return LocationResult(
        city: parsed.city,
        country: parsed.country,
        countryCode: parsed.countryCode,
        latitude: lat,
        longitude: lng,
      );
    } catch (_) {
      return null;
    }
  }

  /// Searches city & country suggestions for autocomplete.
  /// Returns an empty list on network errors so manual entry is never blocked.
  Future<List<LocationSuggestion>> searchCitySuggestions(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    try {
      final response = await _dio.get<List<dynamic>>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': trimmed,
          'format': 'jsonv2',
          'addressdetails': 1,
          'limit': 6,
        },
      );

      final items = response.data;
      if (items == null) return const [];

      final seenKeys = <String>{};
      final suggestions = <LocationSuggestion>[];

      for (final raw in items) {
        if (raw is! Map<String, dynamic>) continue;
        final address = raw['address'];
        if (address is! Map<String, dynamic>) continue;

        final parsed = parseNominatimAddress(address);
        if (parsed.city.isEmpty || parsed.country.isEmpty) continue;

        final dedupKey =
            '${parsed.city.toLowerCase()}|${parsed.country.toLowerCase()}';
        if (!seenKeys.add(dedupKey)) continue;

        suggestions.add(
          LocationSuggestion(
            city: parsed.city,
            country: parsed.country,
            state: parsed.state,
            countryCode: parsed.countryCode,
            latitude: double.tryParse('${raw['lat']}'),
            longitude: double.tryParse('${raw['lon']}'),
          ),
        );
      }

      return suggestions;
    } catch (_) {
      return const [];
    }
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  static ({String city, String state, String country, String countryCode})
  parseNominatimAddress(Map<String, dynamic> address) {
    final city = _firstNonEmpty([
      address['city'] as String?,
      address['town'] as String?,
      address['village'] as String?,
      address['municipality'] as String?,
      address['county'] as String?,
      address['state_district'] as String?,
      address['state'] as String?,
    ]);
    final state = (address['state'] as String? ?? '').trim();
    final country = (address['country'] as String? ?? '').trim();
    final countryCode = (address['country_code'] as String? ?? '')
        .trim()
        .toUpperCase();

    return (
      city: city,
      state: state,
      country: country,
      countryCode: countryCode,
    );
  }

  static String _firstNonEmpty(List<String?> candidates) {
    for (final value in candidates) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }
}
