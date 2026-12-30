import 'dart:async';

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
import 'fullscreen_map_screen.dart';
import 'widgets/quy_nhon_hero_header.dart';

/// Citizen home screen:
/// - Scenic hero banner with search bar
/// - Live "Bản đồ tiện ích & dịch vụ" preview card backed by `/api/feed/map`
/// - Quick utility pills
/// - Live "Bản tin" card backed by `/api/feed/reports`
/// Adapts to a 2-column centered layout on Web / Desktop (`>= 840px`).
class CitizenHomeScreen extends ConsumerStatefulWidget {
  const CitizenHomeScreen({
    super.key,
    required this.onOpenReportsTab,
    this.enableMapTiles = true,
  });

  final VoidCallback onOpenReportsTab;
  final bool enableMapTiles;

  @override
  ConsumerState<CitizenHomeScreen> createState() => _CitizenHomeScreenState();
}

class _CitizenHomeScreenState extends ConsumerState<CitizenHomeScreen> {
  String _searchQuery = '';
  Timer? _searchDebounce;
  late MapBoundsQuery _mapQuery;

  @override
  void initState() {
    super.initState();
    _mapQuery = mapBoundsQuery(
      minLat: kQuyNhonSouthwest.latitude,
      minLng: kQuyNhonSouthwest.longitude,
      maxLat: kQuyNhonNortheast.latitude,
      maxLng: kQuyNhonNortheast.longitude,
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _searchQuery = value.trim());
    });
  }

  void _openFullScreenMap([
    FullscreenMapFilter filter = FullscreenMapFilter.all,
  ]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenMapScreen(
          initialFilter: filter,
          enableTiles: widget.enableMapTiles,
        ),
      ),
    );
  }

  void _onMapBoundsChanged(LatLngBounds bounds, double _) {
    final next = mapBoundsQuery(
      minLat: bounds.south,
      minLng: bounds.west,
      maxLat: bounds.north,
      maxLng: bounds.east,
    );
    if (next != _mapQuery) {
      setState(() => _mapQuery = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final query = feedQuery(limit: 5, search: _searchQuery);
    final feedAsync = ref.watch(feedReportsProvider(query));
    final mapAsync = ref.watch(mapMarkersProvider(_mapQuery));

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      body: isWide
          ? _buildWebLayout(context, feedAsync, mapAsync, query)
          : _buildMobileLayout(context, feedAsync, mapAsync, query),
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    AsyncValue<FeedReportsPage> feedAsync,
    AsyncValue<List<FeedReport>> mapAsync,
    FeedQuery feedQuery,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(feedReportsProvider(feedQuery));
        ref.invalidate(mapMarkersProvider(_mapQuery));
      },
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                QuyNhonHeroHeader(
                  searchHint: AppStrings.searchHomeHint,
                  onSearchChanged: _onSearchChanged,
                  onNotificationTap: () => context.showInfoSnackBar(
                    AppStrings.notificationsComingSoon,
                  ),
                  onGridTap: _openFullScreenMap,
                ),
                Padding(
                  padding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top + 206,
                    left: 16,
                    right: 16,
                  ),
                  child: _buildMapCard(
                    context,
                    height: 186,
                    interactive: false,
                    mapAsync: mapAsync,
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: _buildLatestReportsCard(context, feedAsync, feedQuery),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebLayout(
    BuildContext context,
    AsyncValue<FeedReportsPage> feedAsync,
    AsyncValue<List<FeedReport>> mapAsync,
    FeedQuery feedQuery,
  ) {
    return Column(
      children: [
        QuyNhonHeroHeader(
          searchHint: AppStrings.searchHomeHint,
          subtitle: AppStrings.brandHeaderSubtitle,
          height: 164,
          compact: true,
          onSearchChanged: _onSearchChanged,
          onNotificationTap: () => context.showInfoSnackBar(
            AppStrings.notificationsComingSoon,
          ),
          onGridTap: _openFullScreenMap,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          _buildQuickActionsCard(context),
                          const SizedBox(height: 16),
                          _buildLatestReportsCard(
                              context, feedAsync, feedQuery),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 6,
                      child: _buildMapCard(
                        context,
                        height: 460,
                        interactive: true,
                        mapAsync: mapAsync,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMapCard(
    BuildContext context, {
    required double height,
    required bool interactive,
    required AsyncValue<List<FeedReport>> mapAsync,
  }) {
    final pins = (mapAsync.value ?? const <FeedReport>[])
        .map((m) => m.toMapPin(onTap: _openFullScreenMap))
        .toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CitizenPalette.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CitizenPalette.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  AppStrings.mapCardTitle,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _openFullScreenMap,
                style: TextButton.styleFrom(
                  foregroundColor: CitizenPalette.primaryEmerald,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                ),
                icon: const Icon(Icons.open_in_full_rounded, size: 16),
                label: const Text(
                  'Mở rộng',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  QuyNhonMapView(
                    pins: pins,
                    initialZoom: interactive ? 13.5 : 13.0,
                    interactive: interactive,
                    showAttribution: interactive,
                    enableTiles: widget.enableMapTiles,
                    onBoundsChanged: interactive ? _onMapBoundsChanged : null,
                  ),
                  if (mapAsync.isLoading)
                    const Positioned(
                      top: 10,
                      left: 10,
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  if (!interactive)
                    Positioned.fill(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('home-map-preview-tap'),
                          onTap: _openFullScreenMap,
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.open_in_full_rounded,
                                        color: Colors.white,
                                        size: 13,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        AppStrings.mapExpandHint,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (!interactive) ...[
            const SizedBox(height: 12),
            _buildQuickUtilityRow(context),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickActionsCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CitizenPalette.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CitizenPalette.border(context)),
      ),
      child: _buildQuickUtilityRow(context),
    );
  }

  Widget _buildQuickUtilityRow(BuildContext context) {
    final items = [
      (
        label: AppStrings.quickHealth,
        icon: Icons.medical_services_outlined,
        onTap: () => _openFullScreenMap(FullscreenMapFilter.urgent),
      ),
      (
        label: AppStrings.quickTraffic,
        icon: Icons.directions_car_outlined,
        onTap: () => _openFullScreenMap(FullscreenMapFilter.inProgress),
      ),
      (
        label: AppStrings.quickAdmin,
        icon: Icons.account_balance_outlined,
        onTap: () => _openFullScreenMap(FullscreenMapFilter.all),
      ),
      (
        label: AppStrings.quickReport,
        icon: Icons.chat_bubble_outline_rounded,
        onTap: widget.onOpenReportsTab,
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items
            .map(
              (item) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: OutlinedButton.icon(
                  onPressed: item.onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.primaryTextColor,
                    side: BorderSide(color: CitizenPalette.border(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  icon: Icon(
                    item.icon,
                    size: 16,
                    color: CitizenPalette.primaryEmerald,
                  ),
                  label: Text(
                    item.label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildLatestReportsCard(
    BuildContext context,
    AsyncValue<FeedReportsPage> feedAsync,
    FeedQuery feedQuery,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CitizenPalette.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CitizenPalette.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  AppStrings.newsSectionTitle,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onOpenReportsTab,
                style: TextButton.styleFrom(
                  foregroundColor: CitizenPalette.primaryEmerald,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 32),
                ),
                child: const Text(
                  AppStrings.seeAll,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          feedAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Text(
                    'Không thể tải bản tin phản ánh.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: context.secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(feedReportsProvider(feedQuery)),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
            data: (page) {
              if (page.items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      AppStrings.emptyReportsFiltered,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ),
                );
              }
              return Column(
                children: List.generate(page.items.length, (index) {
                  final item = page.items[index];
                  final (tagBg, tagFg) = _statusColors(item);
                  return Column(
                    children: [
                      if (index > 0)
                        Divider(
                          height: 20,
                          color: CitizenPalette.border(context),
                        ),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => context
                            .push(Routes.reportDetailPath(item.idString)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: tagBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ReportThumbnail(
                                  url: item.thumbnailUrl,
                                  fallbackIcon: item.isUrgent
                                      ? Icons.warning_amber_rounded
                                      : Icons.campaign_outlined,
                                  fallbackColor: tagFg,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          item.timeAgoLabel,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: context.secondaryTextColor,
                                          ),
                                        ),
                                        Text(
                                          '•',
                                          style: TextStyle(
                                            color: context.secondaryTextColor,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: tagBg,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            item.categoryName ??
                                                item.status.label,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: tagFg,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }

  (Color, Color) _statusColors(FeedReport item) {
    if (item.isUrgent) {
      return (
        AppColors.rambutan100.withValues(alpha: 0.14),
        AppColors.rambutan100,
      );
    }
    if (item.status == ReportStatus.resolved ||
        item.status == ReportStatus.closed) {
      return (CitizenPalette.resolvedBg, CitizenPalette.resolvedFg);
    }
    return (CitizenPalette.progressBg, CitizenPalette.progressFg);
  }
}
