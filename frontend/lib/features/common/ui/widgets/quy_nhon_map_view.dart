import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../constants/app_strings.dart';
import '../../../../theme/app_colors.dart';

/// Center of Quy Nhon city area.
const LatLng kQuyNhonCenter = LatLng(13.7820, 109.2197);

/// Approximate bounding box covering Quy Nhon wards (including Nhon Chau).
const LatLng kQuyNhonSouthwest = LatLng(13.6000, 109.1100);
const LatLng kQuyNhonNortheast = LatLng(13.9450, 109.3650);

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

/// A cluster of one or more [ReportMapPin] items grouped by spatial grid at [zoom].
class ReportPinCluster {
  const ReportPinCluster({
    required this.center,
    required this.pins,
  });

  final LatLng center;
  final List<ReportMapPin> pins;

  bool get isCluster => pins.length > 1;
  bool get hasUrgent => pins.any((p) => p.isUrgent);
}

/// Groups nearby [pins] into spatial clusters when zoomed out (`zoom < 15.5`).
List<ReportPinCluster> clusterMapPins(
  List<ReportMapPin> pins,
  double zoom, {
  double disableClusterAtZoom = 15.5,
}) {
  if (pins.isEmpty) return const [];
  if (zoom >= disableClusterAtZoom || pins.length == 1) {
    return pins
        .map((p) => ReportPinCluster(center: p.position, pins: [p]))
        .toList();
  }

  final cellDeg = 90.0 / math.pow(2, zoom);
  final buckets = <String, List<ReportMapPin>>{};

  for (final pin in pins) {
    final row = (pin.position.latitude / cellDeg).floor();
    final col = (pin.position.longitude / cellDeg).floor();
    final key = '$row:$col';
    buckets.putIfAbsent(key, () => <ReportMapPin>[]).add(pin);
  }

  return buckets.values.map((group) {
    if (group.length == 1) {
      return ReportPinCluster(center: group.first.position, pins: group);
    }
    var latSum = 0.0;
    var lngSum = 0.0;
    for (final p in group) {
      latSum += p.position.latitude;
      lngSum += p.position.longitude;
    }
    return ReportPinCluster(
      center: LatLng(latSum / group.length, lngSum / group.length),
      pins: group,
    );
  }).toList();
}

/// Cross-platform OpenStreetMap view via `flutter_map` (Android, iOS, Web, Desktop),
/// constrained to Quy Nhon bounds (FR-BD05) with zoom-based marker clustering
/// and viewport bounds callbacks.
class QuyNhonMapView extends StatefulWidget {
  const QuyNhonMapView({
    super.key,
    this.mapController,
    this.initialTarget = kQuyNhonCenter,
    this.initialZoom = 14,
    this.pins = const [],
    this.enableTiles = true,
    this.enableClustering = true,
    this.interactive = true,
    this.showAttribution = true,
    this.onTap,
    this.onMapReady,
    this.onBoundsChanged,
  });

  final MapController? mapController;
  final LatLng initialTarget;
  final double initialZoom;
  final List<ReportMapPin> pins;
  final bool enableTiles;
  final bool enableClustering;
  final bool interactive;
  final bool showAttribution;
  final void Function(TapPosition tapPosition, LatLng point)? onTap;
  final VoidCallback? onMapReady;
  final void Function(LatLngBounds bounds, double zoom)? onBoundsChanged;

  @override
  State<QuyNhonMapView> createState() => _QuyNhonMapViewState();
}

class _QuyNhonMapViewState extends State<QuyNhonMapView> {
  MapController? _internalController;
  late double _currentZoom;
  Timer? _boundsDebounce;

  MapController get _controller =>
      widget.mapController ?? (_internalController ??= MapController());

  @override
  void initState() {
    super.initState();
    _currentZoom = widget.initialZoom;
  }

  @override
  void dispose() {
    _boundsDebounce?.cancel();
    _internalController?.dispose();
    super.dispose();
  }

  void _handleMapEvent(MapEvent event) {
    final nextZoom = event.camera.zoom;
    if ((nextZoom - _currentZoom).abs() >= 0.25) {
      setState(() => _currentZoom = nextZoom);
    }

    if (widget.onBoundsChanged == null) return;

    final shouldNotify = event is MapEventMoveEnd ||
        event is MapEventFlingAnimationEnd ||
        event is MapEventDoubleTapZoomEnd ||
        event is MapEventScrollWheelZoom;
    if (!shouldNotify) return;

    _boundsDebounce?.cancel();
    _boundsDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final camera = _controller.camera;
      widget.onBoundsChanged?.call(camera.visibleBounds, camera.zoom);
    });
  }

  void _zoomIntoCluster(ReportPinCluster cluster) {
    final nextZoom = (_currentZoom + 2.0).clamp(10.5, 17.5);
    _controller.move(cluster.center, nextZoom);
    setState(() => _currentZoom = nextZoom);
    if (widget.onBoundsChanged != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final camera = _controller.camera;
        widget.onBoundsChanged?.call(camera.visibleBounds, camera.zoom);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final clusters = widget.enableClustering
        ? clusterMapPins(widget.pins, _currentZoom)
        : widget.pins
            .map((p) => ReportPinCluster(center: p.position, pins: [p]))
            .toList();

    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: widget.initialTarget,
        initialZoom: widget.initialZoom,
        minZoom: 10.5,
        maxZoom: 19,
        cameraConstraint: CameraConstraint.contain(bounds: kQuyNhonBounds),
        interactionOptions: InteractionOptions(
          flags:
              widget.interactive ? InteractiveFlag.all : InteractiveFlag.none,
        ),
        onTap: widget.onTap,
        onMapReady: () {
          widget.onMapReady?.call();
          if (widget.onBoundsChanged != null) {
            final camera = _controller.camera;
            widget.onBoundsChanged?.call(camera.visibleBounds, camera.zoom);
          }
        },
        onMapEvent: _handleMapEvent,
      ),
      children: [
        if (widget.enableTiles)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'vn.iquynhon.app',
          ),
        MarkerLayer(
          markers: clusters.map((cluster) {
            if (cluster.isCluster) {
              return Marker(
                key: ValueKey(
                  'cluster-${cluster.pins.length}-${cluster.center.latitude.toStringAsFixed(4)}-${cluster.center.longitude.toStringAsFixed(4)}',
                ),
                point: cluster.center,
                width: 48,
                height: 48,
                child: _ClusterMarkerWidget(
                  count: cluster.pins.length,
                  hasUrgent: cluster.hasUrgent,
                  onTap: () => _zoomIntoCluster(cluster),
                ),
              );
            }

            final pin = cluster.pins.first;
            return Marker(
              key: ValueKey('pin-${pin.id}'),
              point: pin.position,
              width: 56,
              height: 64,
              alignment: Alignment.topCenter,
              child: _ReportMarkerWidget(pin: pin),
            );
          }).toList(),
        ),
        if (widget.showAttribution)
          SimpleAttributionLayer.singleLink(
            text: AppStrings.mapOsmAttribution,
          ),
      ],
    );
  }
}

class _ClusterMarkerWidget extends StatelessWidget {
  const _ClusterMarkerWidget({
    required this.count,
    required this.hasUrgent,
    required this.onTap,
  });

  final int count;
  final bool hasUrgent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = hasUrgent ? AppColors.rambutan100 : const Color(0xFF0E7C5B);

    return Semantics(
      button: true,
      label: 'Cụm $count sự cố',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.mono0, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            count > 99 ? '99+' : '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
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
        message:
            pin.subtitle == null ? pin.title : '${pin.title} · ${pin.subtitle}',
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
                child: ReportThumbnail(
                  url: pin.thumbnailUrl,
                  fallbackIcon: pin.isUrgent
                      ? Icons.warning_amber_rounded
                      : Icons.location_on_rounded,
                  fallbackColor: borderColor,
                  iconSize: 24,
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

/// Reusable network thumbnail with icon fallback for report pins and cards.
class ReportThumbnail extends StatelessWidget {
  const ReportThumbnail({
    super.key,
    required this.url,
    required this.fallbackIcon,
    required this.fallbackColor,
    this.iconSize = 24,
  });

  final String? url;
  final IconData fallbackIcon;
  final Color fallbackColor;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(fallbackIcon, color: fallbackColor, size: iconSize);
    if (url == null || url!.isEmpty) return fallback;
    return Image.network(
      url!,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}
