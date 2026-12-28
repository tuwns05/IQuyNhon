import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../constants/app_strings.dart';
import '../../../../theme/app_colors.dart';

/// Center of Quy Nhon city area.
const LatLng kQuyNhonCenter = LatLng(13.7820, 109.2197);

/// Approximate bounding box covering Quy Nhon wards (including Nhon Chau).
const LatLng kQuyNhonSouthwest = LatLng(13.6100, 109.1200);
const LatLng kQuyNhonNortheast = LatLng(13.9400, 109.3600);

final LatLngBounds kQuyNhonBounds = LatLngBounds(
  kQuyNhonSouthwest,
  kQuyNhonNortheast,
);

bool isWithinQuyNhonBounds(double lat, double lng) {
  return lat >= kQuyNhonSouthwest.latitude &&
      lat <= kQuyNhonNortheast.latitude &&
      lng >= kQuyNhonSouthwest.longitude &&
      lng <= kQuyNhonNortheast.longitude;
}

LatLng clampToQuyNhonBounds(LatLng target) {
  final lat = target.latitude
      .clamp(kQuyNhonSouthwest.latitude, kQuyNhonNortheast.latitude);
  final lng = target.longitude
      .clamp(kQuyNhonSouthwest.longitude, kQuyNhonNortheast.longitude);
  return LatLng(lat, lng);
}

/// Pin model rendered on [QuyNhonMapView] matching Spec FR-BD01:
/// red border/dot for urgent, blue for normal, grey for resolved.
class ReportMapPin {
  const ReportMapPin({
    required this.id,
    required this.position,
    required this.title,
    this.subtitle,
    this.isUrgent = false,
    this.isResolved = false,
    this.thumbnailUrl,
    this.onTap,
  });

  final String id;
  final LatLng position;
  final String title;
  final String? subtitle;
  final bool isUrgent;
  final bool isResolved;
  final String? thumbnailUrl;
  final VoidCallback? onTap;

  Color get accentColor {
    if (isResolved) return AppColors.mono60;
    if (isUrgent) return AppColors.rambutan100;
    return AppColors.blueberry100;
  }
}

/// Cross-platform OpenStreetMap view via `flutter_map` (Android, iOS, Web, Desktop),
/// constrained to Quy Nhon bounds (FR-BD05).
class QuyNhonMapView extends StatelessWidget {
  const QuyNhonMapView({
    super.key,
    this.mapController,
    this.initialTarget = kQuyNhonCenter,
    this.initialZoom = 14,
    this.pins = const [],
    this.enableTiles = true,
    this.interactive = true,
    this.showAttribution = true,
    this.onTap,
    this.onMapReady,
  });

  final MapController? mapController;
  final LatLng initialTarget;
  final double initialZoom;
  final List<ReportMapPin> pins;
  final bool enableTiles;
  final bool interactive;
  final bool showAttribution;
  final void Function(TapPosition tapPosition, LatLng point)? onTap;
  final VoidCallback? onMapReady;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: initialTarget,
        initialZoom: initialZoom,
        minZoom: 10.5,
        maxZoom: 19,
        cameraConstraint: CameraConstraint.contain(bounds: kQuyNhonBounds),
        interactionOptions: InteractionOptions(
          flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
        ),
        onTap: onTap,
        onMapReady: onMapReady,
      ),
      children: [
        if (enableTiles)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.henry.flutter_mvvm_riverpod',
          ),
        MarkerLayer(
          markers: pins
              .map(
                (pin) => Marker(
                  key: ValueKey('pin-${pin.id}'),
                  point: pin.position,
                  width: 56,
                  height: 64,
                  alignment: Alignment.topCenter,
                  child: _ReportMarkerWidget(pin: pin),
                ),
              )
              .toList(),
        ),
        if (showAttribution)
          SimpleAttributionLayer.singleLink(
            text: AppStrings.mapOsmAttribution,
          ),
      ],
    );
  }
}

class _ReportMarkerWidget extends StatelessWidget {
  const _ReportMarkerWidget({required this.pin});

  final ReportMapPin pin;

  @override
  Widget build(BuildContext context) {
    final borderColor = pin.accentColor;

    return Semantics(
      button: true,
      label: pin.title,
      child: Tooltip(
        message: pin.subtitle == null ? pin.title : '${pin.title} · ${pin.subtitle}',
        child: GestureDetector(
          onTap: pin.onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.mono0,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: pin.thumbnailUrl != null && pin.thumbnailUrl!.isNotEmpty
                    ? Image.network(
                        pin.thumbnailUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _PinFallbackIcon(
                          color: borderColor,
                          isUrgent: pin.isUrgent,
                        ),
                      )
                    : _PinFallbackIcon(
                        color: borderColor,
                        isUrgent: pin.isUrgent,
                      ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: borderColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.mono0, width: 2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinFallbackIcon extends StatelessWidget {
  const _PinFallbackIcon({required this.color, required this.isUrgent});

  final Color color;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    return Icon(
      isUrgent ? Icons.warning_amber_rounded : Icons.location_on_rounded,
      color: color,
      size: 24,
    );
  }
}
