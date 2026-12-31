import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

enum LocationFailureReason {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
}

class DeviceLocationResult {
  const DeviceLocationResult({
    this.position,
    this.streetAddress,
    this.failure,
    this.errorMessage,
  });

  final LatLng? position;
  final String? streetAddress;
  final LocationFailureReason? failure;
  final String? errorMessage;

  bool get isSuccess => position != null && failure == null;
}

final deviceLocationServiceProvider = Provider<DeviceLocationService>(
  (ref) => DeviceLocationService(),
);

class DeviceLocationService {
  DeviceLocationService({Dio? geocoderDio})
      : _geocoderDio = geocoderDio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 5),
                receiveTimeout: const Duration(seconds: 5),
                sendTimeout: const Duration(seconds: 5),
                headers: const {
                  'Accept': 'application/json',
                  'Accept-Language': 'vi',
                },
              ),
            );

  final Dio _geocoderDio;

  Future<DeviceLocationResult> requestAndFetchCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const DeviceLocationResult(
          failure: LocationFailureReason.serviceDisabled,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const DeviceLocationResult(
          failure: LocationFailureReason.permissionDenied,
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const DeviceLocationResult(
          failure: LocationFailureReason.permissionDeniedForever,
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      final latLng = LatLng(pos.latitude, pos.longitude);
      final streetAddress = await _reverseStreetAddress(latLng);

      return DeviceLocationResult(
        position: latLng,
        streetAddress: streetAddress,
      );
    } on MissingPluginException catch (e) {
      return DeviceLocationResult(
        failure: LocationFailureReason.unavailable,
        errorMessage: e.message,
      );
    } on PlatformException catch (e) {
      return DeviceLocationResult(
        failure: LocationFailureReason.unavailable,
        errorMessage: e.message,
      );
    } on TimeoutException catch (e) {
      return DeviceLocationResult(
        failure: LocationFailureReason.unavailable,
        errorMessage: e.message,
      );
    } catch (e) {
      return DeviceLocationResult(
        failure: LocationFailureReason.unavailable,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> openAppSettings() async {
    if (kIsWeb) return;
    try {
      await Geolocator.openAppSettings();
    } catch (_) {
      // Ignore on unsupported platforms.
    }
  }

  Future<String?> _reverseStreetAddress(LatLng point) async {
    try {
      final response = await _geocoderDio.get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': point.latitude,
          'lon': point.longitude,
          'accept-language': 'vi',
        },
      );
      final data = response.data;
      if (data == null) return null;

      final addressMap = data['address'];
      if (addressMap is Map<String, dynamic>) {
        final formatted = formatNominatimAddress(addressMap);
        if (formatted != null && formatted.isNotEmpty) {
          return formatted;
        }
      }

      final displayName = (data['display_name'] as String?)?.trim();
      if (displayName != null && displayName.isNotEmpty) {
        final segments = displayName
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        return segments.take(4).join(', ');
      }
      return null;
    } catch (_) {
      // Fall back gracefully to /api/geo/reverse formattedArea on the screen.
      return null;
    }
  }

  @visibleForTesting
  static String? formatNominatimAddress(Map<String, dynamic> address) {
    String? pick(List<String> keys) {
      for (final key in keys) {
        final val = (address[key] as String?)?.trim();
        if (val != null && val.isNotEmpty) return val;
      }
      return null;
    }

    final houseNumber = pick(['house_number']);
    final road = pick(['road', 'pedestrian', 'footway', 'path']);
    final streetLine = [
      if (houseNumber != null) houseNumber,
      if (road != null) road,
    ].join(' ').trim();

    final neighbourhood = pick(['quarter', 'neighbourhood', 'suburb', 'hamlet']);
    final area = pick(['city_district', 'town', 'city', 'county']);

    final parts = <String>[];
    for (final part in [streetLine, neighbourhood, area]) {
      if (part != null && part.isNotEmpty && !parts.contains(part)) {
        parts.add(part);
      }
    }

    return parts.isEmpty ? null : parts.join(', ');
  }
}
