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
import '../../news/provider/news_providers.dart';
import '../model/feed_models.dart';
import '../provider/feed_providers.dart';
import 'fullscreen_map_screen.dart';
import 'widgets/news_carousel_card.dart';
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
    final query = feedQuery(limit: isWide ? 8 : 5, search: _searchQuery);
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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: _buildLatestReportsCard(
                context,
                feedAsync,
                feedQuery,
                isWide: false,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              child: NewsCarouselCard(
                isWide: false,
                articles: ref.watch(displayNewsArticlesProvider),
              ),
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
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1520),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _buildLatestReportsCard(
                        context,
                        feedAsync,
                        feedQuery,
                        isWide: true,
                      ),
                    ),
                    const SizedBox(width: 28),
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildMapCard(
                            context,
                            height: 500,
                            interactive: true,
                            mapAsync: mapAsync,
                          ),
                          const SizedBox(height: 20),
                          NewsCarouselCard(
                            isWide: true,
                            articles: ref.watch(displayNewsArticlesProvider),
                          ),
                        ],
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
        ],
      ),
    );
  }

  Widget _buildLatestReportsCard(
    BuildContext context,
    AsyncValue<FeedReportsPage> feedAsync,
    FeedQuery feedQuery, {
    required bool isWide,
  }) {
    final totalCount = feedAsync.value?.totalAcrossStatuses ?? 0;

    return Container(
      padding: EdgeInsets.all(isWide ? 22 : 16),
      decoration: BoxDecoration(
        color: CitizenPalette.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CitizenPalette.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      AppStrings.newsSectionTitle,
                      style: TextStyle(
                        fontSize: isWide ? 19 : 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (totalCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: CitizenPalette.resolvedBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$totalCount phản ánh',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: CitizenPalette.resolvedFg,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: widget.onOpenReportsTab,
                style: TextButton.styleFrom(
                  foregroundColor: CitizenPalette.primaryEmerald,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 34),
                ),
                label: Text(
                  AppStrings.seeAll,
                  style: TextStyle(
                    fontSize: isWide ? 14 : 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                iconAlignment: IconAlignment.end,
              ),
            ],
          ),
          SizedBox(height: isWide ? 12 : 8),
          feedAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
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
                  padding: const EdgeInsets.symmetric(vertical: 24),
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
                  final (statusBg, statusFg) = _statusColors(item);
                  final thumbSize = isWide ? 84.0 : 68.0;
                  final addressText = _formatAddressWithWard(item);

                  return Column(
                    children: [
                      if (index > 0)
                        Divider(
                          height: isWide ? 24 : 20,
                          color: CitizenPalette.border(context),
                        ),
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => context
                            .push(Routes.reportDetailPath(item.idString)),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: isWide ? 12 : 8,
                            horizontal: isWide ? 8 : 2,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: thumbSize,
                                height: thumbSize,
                                decoration: BoxDecoration(
                                  color: statusBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: CitizenPalette.border(context),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ReportThumbnail(
                                  url: item.thumbnailUrl,
                                  fallbackIcon: item.isUrgent
                                      ? Icons.warning_amber_rounded
                                      : Icons.campaign_outlined,
                                  fallbackColor: statusFg,
                                ),
                              ),
                              SizedBox(width: isWide ? 16 : 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (isWide)
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                                height: 1.3,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          _buildStatusBadges(
                                            item,
                                            statusBg: statusBg,
                                            statusFg: statusFg,
                                          ),
                                        ],
                                      )
                                    else ...[
                                      Text(
                                        item.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          height: 1.3,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      _buildStatusBadges(
                                        item,
                                        statusBg: statusBg,
                                        statusFg: statusFg,
                                      ),
                                    ],
                                    if (item.description != null &&
                                        item.description!.isNotEmpty) ...[
                                      const SizedBox(height: 5),
                                      Text(
                                        item.description!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: isWide ? 13.5 : 12.5,
                                          color: context.secondaryTextColor,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                    if (addressText.isNotEmpty) ...[
                                      const SizedBox(height: 7),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.place_outlined,
                                            size: isWide ? 15 : 14,
                                            color:
                                                CitizenPalette.primaryEmerald,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              addressText,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: isWide ? 13 : 12,
                                                fontWeight: FontWeight.w500,
                                                color:
                                                    context.secondaryTextColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        if (item.categoryName != null &&
                                            item.categoryName!.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: CitizenPalette.canvas(
                                                context,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: CitizenPalette.border(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            child: Text(
                                              item.categoryName!,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: context.primaryTextColor,
                                              ),
                                            ),
                                          ),
                                        if (item.assignedAgencyName != null &&
                                            item.assignedAgencyName!.isNotEmpty)
                                          _MetaInfoChip(
                                            icon: Icons.engineering_outlined,
                                            label: item.assignedAgencyName!,
                                          ),
                                        _MetaInfoChip(
                                          icon: Icons.schedule_rounded,
                                          label: item.timeAgoLabel,
                                        ),
                                        _MetaInfoChip(
                                          icon: Icons.thumb_up_alt_outlined,
                                          label: '${item.upvoteCount}',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (isWide) ...[
                                const SizedBox(width: 8),
                                Padding(
                                  padding: const EdgeInsets.only(top: 24),
                                  child: Icon(
                                    Icons.chevron_right_rounded,
                                    color: context.secondaryTextColor,
                                  ),
                                ),
                              ],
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

  Widget _buildStatusBadges(
    FeedReport item, {
    required Color statusBg,
    required Color statusFg,
  }) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        if (item.isUrgent)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: AppColors.rambutan100.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'Khẩn cấp',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.rambutan100,
              ),
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            item.status.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: statusFg,
            ),
          ),
        ),
      ],
    );
  }

  String _formatAddressWithWard(FeedReport item) {
    final addr = item.address.trim();
    final ward = item.wardName?.trim() ?? '';
    if (addr.isEmpty) return ward;
    if (ward.isEmpty || addr.toLowerCase().contains(ward.toLowerCase())) {
      return addr;
    }
    return '$addr · $ward';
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

class _MetaInfoChip extends StatelessWidget {
  const _MetaInfoChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: context.secondaryTextColor),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: context.secondaryTextColor,
            ),
          ),
        ),
      ],
    );
  }
}
