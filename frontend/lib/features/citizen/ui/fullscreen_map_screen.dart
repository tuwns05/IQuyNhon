import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_strings.dart';
import '../../../constants/domain_enums.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../common/ui/widgets/quy_nhon_map_view.dart';
import '../model/feed_models.dart';
import '../provider/feed_providers.dart';
import 'widgets/quy_nhon_hero_header.dart';

enum FullscreenMapFilter {
  all(AppStrings.mapFilterAll),
  urgent(AppStrings.mapFilterUrgent),
  inProgress(AppStrings.mapFilterInProgress),
  resolved(AppStrings.mapFilterResolved);

  const FullscreenMapFilter(this.label);
  final String label;
}

/// Fullscreen interactive OpenStreetMap view backed by live `/api/feed/map`:
/// - Automatically reloads markers for the current visible bounding box
/// - Clusters nearby markers when zoomed out
/// - Displays report thumbnail directly on each pin
class FullScreenMapScreen extends ConsumerStatefulWidget {
  const FullScreenMapScreen({
    super.key,
    this.initialFilter = FullscreenMapFilter.all,
    this.enableTiles = true,
  });

  final FullscreenMapFilter initialFilter;
  final bool enableTiles;

  @override
  ConsumerState<FullScreenMapScreen> createState() =>
      _FullScreenMapScreenState();
}

class _FullScreenMapScreenState extends ConsumerState<FullScreenMapScreen> {
  final MapController _mapController = MapController();
  late FullscreenMapFilter _filter;
  FeedReport? _selectedReport;
  late LatLngBounds _visibleBounds;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    _visibleBounds = kQuyNhonBounds;
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  MapBoundsQuery get _currentQuery {
    return mapBoundsQuery(
      minLat: _visibleBounds.south,
      minLng: _visibleBounds.west,
      maxLat: _visibleBounds.north,
      maxLng: _visibleBounds.east,
      status: switch (_filter) {
        FullscreenMapFilter.inProgress => ReportStatus.inProgress,
        FullscreenMapFilter.resolved => ReportStatus.resolved,
        _ => null,
      },
      reportType:
          _filter == FullscreenMapFilter.urgent ? ReportType.urgent : null,
    );
  }

  void _onBoundsChanged(LatLngBounds bounds, double _) {
    setState(() => _visibleBounds = bounds);
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(10.5, 19.0);
    _mapController.move(camera.center, nextZoom);
  }

  void _recenter() {
    _mapController.move(kQuyNhonCenter, 14);
  }

  @override
  Widget build(BuildContext context) {
    final query = _currentQuery;
    final mapAsync = ref.watch(mapMarkersProvider(query));
    final markers = mapAsync.value ?? const <FeedReport>[];
    final pins = markers
        .map(
            (m) => m.toMapPin(onTap: () => setState(() => _selectedReport = m)))
        .toList();

    return Scaffold(
      body: SizedBox.expand(
        child: Stack(
          children: [
            Positioned.fill(
              child: QuyNhonMapView(
                mapController: _mapController,
                pins: pins,
                enableTiles: widget.enableTiles,
                onBoundsChanged: _onBoundsChanged,
                onTap: (_, __) {
                  if (_selectedReport != null) {
                    setState(() => _selectedReport = null);
                  }
                },
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 128,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.22),
                        Colors.black.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: Row(
                        children: [
                          Material(
                            color: CitizenPalette.card(context),
                            elevation: 3,
                            borderRadius: BorderRadius.circular(14),
                            child: IconButton(
                              tooltip: 'Quay lại',
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Material(
                              color: CitizenPalette.card(context),
                              elevation: 3,
                              borderRadius: BorderRadius.circular(14),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${AppStrings.mapFullscreenTitle} (${markers.length})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (mapAsync.isLoading)
                                      const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        scrollDirection: Axis.horizontal,
                        itemCount: FullscreenMapFilter.values.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final item = FullscreenMapFilter.values[index];
                          final selected = item == _filter;
                          return ChoiceChip(
                            label: Text(item.label),
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: item == FullscreenMapFilter.urgent
                                ? AppColors.rambutan100
                                : CitizenPalette.primaryEmerald,
                            backgroundColor: CitizenPalette.card(context),
                            labelStyle: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : context.primaryTextColor,
                            ),
                            shape: const StadiumBorder(),
                            side: BorderSide(
                              color: CitizenPalette.border(context),
                            ),
                            onSelected: (_) {
                              setState(() {
                                _filter = item;
                                _selectedReport = null;
                              });
                            },
                          );
                        },
                      ),
                    ),
                    if (mapAsync.hasError)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Material(
                          color: AppColors.rambutan100,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Không thể tải dữ liệu bản đồ.',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      ref.invalidate(mapMarkersProvider(query)),
                                  child: const Text(
                                    'Thử lại',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_selectedReport == null)
              Positioned(
                left: 12,
                right: 68,
                bottom: 56,
                child: SafeArea(
                  top: false,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color:
                          CitizenPalette.card(context).withValues(alpha: 0.94),
                      elevation: 3,
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: const [
                            _LegendDot(
                              color: AppColors.rambutan100,
                              label: 'Khẩn cấp',
                            ),
                            _LegendDot(
                              color: AppColors.blueberry100,
                              label: 'Thường',
                            ),
                            _LegendDot(
                              color: AppColors.mono60,
                              label: 'Đã xử lý',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 12,
              bottom: _selectedReport == null ? 56 : 196,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MapControlButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Phóng to',
                      onTap: () => _zoomBy(1),
                    ),
                    const SizedBox(height: 8),
                    _MapControlButton(
                      icon: Icons.remove_rounded,
                      tooltip: 'Thu nhỏ',
                      onTap: () => _zoomBy(-1),
                    ),
                    const SizedBox(height: 8),
                    _MapControlButton(
                      icon: Icons.my_location_rounded,
                      tooltip: 'Về trung tâm Quy Nhơn',
                      onTap: _recenter,
                    ),
                  ],
                ),
              ),
            ),
            if (_selectedReport != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 16,
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: _PinSummaryCard(
                        report: _selectedReport!,
                        onClose: () => setState(() => _selectedReport = null),
                        onOpenDetail: () {
                          context.push(
                            Routes.reportDetailPath(_selectedReport!.idString),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: context.primaryTextColor,
          ),
        ),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CitizenPalette.card(context),
      elevation: 3,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 22),
          ),
        ),
      ),
    );
  }
}

class _PinSummaryCard extends StatelessWidget {
  const _PinSummaryCard({
    required this.report,
    required this.onClose,
    required this.onOpenDetail,
  });

  final FeedReport report;
  final VoidCallback onClose;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final badgeColor = report.isUrgent
        ? AppColors.rambutan100
        : (report.isResolved
            ? CitizenPalette.resolvedFg
            : CitizenPalette.progressFg);
    final badgeBg = report.isUrgent
        ? AppColors.rambutan100.withValues(alpha: 0.14)
        : (report.isResolved
            ? CitizenPalette.resolvedBg
            : CitizenPalette.progressBg);

    return Material(
      color: CitizenPalette.card(context),
      elevation: 8,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ReportThumbnail(
                    url: report.thumbnailUrl,
                    fallbackIcon: report.isUrgent
                        ? Icons.warning_amber_rounded
                        : Icons.location_on_rounded,
                    fallbackColor: badgeColor,
                    iconSize: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${report.wardName ?? 'Quy Nhơn'} · ${report.timeAgoLabel}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: context.secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  visualDensity: VisualDensity.compact,
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: FilledButton(
                onPressed: onOpenDetail,
                style: FilledButton.styleFrom(
                  backgroundColor: CitizenPalette.primaryEmerald,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(AppStrings.viewDetail),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
