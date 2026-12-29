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

enum _FeedFilter { all, inProgress, pendingVerification, resolved }

/// Community reports feed backed by real `/api/feed/reports` and `/api/feed/map`.
/// Citizens automatically never receive PENDING/REJECTED/CANCELLED reports.
class CommunityFeedScreen extends ConsumerStatefulWidget {
  const CommunityFeedScreen({
    super.key,
    this.enableMapTiles = true,
  });

  final bool enableMapTiles;

  @override
  ConsumerState<CommunityFeedScreen> createState() =>
      _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends ConsumerState<CommunityFeedScreen> {
  _FeedFilter _filter = _FeedFilter.all;
  String _searchQuery = '';
  Timer? _searchDebounce;
  int? _highlightedId;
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

  ReportStatus? get _selectedStatus => switch (_filter) {
        _FeedFilter.all => null,
        _FeedFilter.inProgress => ReportStatus.inProgress,
        _FeedFilter.pendingVerification => ReportStatus.pendingVerification,
        _FeedFilter.resolved => ReportStatus.resolved,
      };

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _searchQuery = value.trim());
    });
  }

  void _openFullscreenMap() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenMapScreen(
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
      status: _selectedStatus,
    );
    if (next != _mapQuery) {
      setState(() => _mapQuery = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final query = feedQuery(
      status: _selectedStatus,
      search: _searchQuery,
    );
    final feedAsync = ref.watch(feedReportsProvider(query));

    final effectiveMapQuery = mapBoundsQuery(
      minLat: _mapQuery.minLat,
      minLng: _mapQuery.minLng,
      maxLat: _mapQuery.maxLat,
      maxLng: _mapQuery.maxLng,
      status: _selectedStatus,
      limit: _mapQuery.limit,
    );
    final mapAsync =
        isWide ? ref.watch(mapMarkersProvider(effectiveMapQuery)) : null;

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      body: isWide
          ? _buildWebSplitView(context, feedAsync, mapAsync!, query)
          : _buildMobileView(context, feedAsync, query),
    );
  }

  Widget _buildMobileView(
    BuildContext context,
    AsyncValue<FeedReportsPage> feedAsync,
    FeedQuery feedQuery,
  ) {
    final page = feedAsync.value;

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(feedReportsProvider(feedQuery)),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: QuyNhonHeroHeader(
              searchHint: AppStrings.searchReportsHint,
              subtitle: AppStrings.brandHeaderSubtitle,
              height: 224,
              onSearchChanged: _onSearchChanged,
              onNotificationTap: () => context.showInfoSnackBar(
                AppStrings.notificationsComingSoon,
              ),
              onGridTap: _openFullscreenMap,
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              color: CitizenPalette.card(context),
              padding: const EdgeInsets.fromLTRB(0, 14, 0, 12),
              child: _buildStatusFilterChips(context, page),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      AppStrings.reportsSectionHeader,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openFullscreenMap,
                    style: TextButton.styleFrom(
                      foregroundColor: CitizenPalette.primaryEmerald,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                    ),
                    icon: const Icon(Icons.map_outlined, size: 17),
                    label: const Text(
                      AppStrings.mapViewLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          feedAsync.when(
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Không thể tải danh sách phản ánh.',
                        style: TextStyle(color: context.secondaryTextColor),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () =>
                            ref.invalidate(feedReportsProvider(feedQuery)),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            data: (data) {
              if (data.items.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        AppStrings.emptyReportsFiltered,
                        style: TextStyle(color: context.secondaryTextColor),
                      ),
                    ),
                  ),
                );
              }
              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverList.separated(
                  itemCount: data.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _ReportCard(
                    report: data.items[index],
                    isSelected: false,
                    onTap: () => context.push(
                      Routes.reportDetailPath(data.items[index].idString),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWebSplitView(
    BuildContext context,
    AsyncValue<FeedReportsPage> feedAsync,
    AsyncValue<List<FeedReport>> mapAsync,
    FeedQuery feedQuery,
  ) {
    final page = feedAsync.value;
    final pins = (mapAsync.value ?? const <FeedReport>[])
        .map((m) =>
            m.toMapPin(onTap: () => setState(() => _highlightedId = m.id)))
        .toList();

    return Column(
      children: [
        QuyNhonHeroHeader(
          searchHint: AppStrings.searchReportsHint,
          subtitle: AppStrings.brandHeaderSubtitle,
          height: 152,
          compact: true,
          onSearchChanged: _onSearchChanged,
          onNotificationTap: () => context.showInfoSnackBar(
            AppStrings.notificationsComingSoon,
          ),
          onGridTap: _openFullscreenMap,
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
                      child: _buildStatusFilterChips(context, page),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
                      child: Text(
                        AppStrings.reportsSectionHeader,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    Expanded(
                      child: feedAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, __) => Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Không thể tải danh sách phản ánh.',
                                style: TextStyle(
                                  color: context.secondaryTextColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: () => ref.invalidate(
                                  feedReportsProvider(feedQuery),
                                ),
                                child: const Text('Thử lại'),
                              ),
                            ],
                          ),
                        ),
                        data: (data) {
                          if (data.items.isEmpty) {
                            return Center(
                              child: Text(
                                AppStrings.emptyReportsFiltered,
                                style: TextStyle(
                                  color: context.secondaryTextColor,
                                ),
                              ),
                            );
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            itemCount: data.items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final item = data.items[index];
                              return _ReportCard(
                                report: item,
                                isSelected: _highlightedId == item.id,
                                onTap: () => context.push(
                                  Routes.reportDetailPath(item.idString),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 16, 20, 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        QuyNhonMapView(
                          pins: pins,
                          initialZoom: 13.2,
                          enableTiles: widget.enableMapTiles,
                          onBoundsChanged: _onMapBoundsChanged,
                        ),
                        if (mapAsync.isLoading)
                          const Positioned(
                            top: 16,
                            left: 16,
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        Positioned(
                          top: 12,
                          right: 12,
                          child: FilledButton.tonalIcon(
                            onPressed: _openFullscreenMap,
                            icon: const Icon(
                              Icons.open_in_full_rounded,
                              size: 16,
                            ),
                            label: const Text('Phóng to'),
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
      ],
    );
  }

  Widget _buildStatusFilterChips(BuildContext context, FeedReportsPage? page) {
    final totalAll = page?.totalAcrossStatuses ?? 0;
    final countInProgress = page?.countForStatus(ReportStatus.inProgress) ?? 0;
    final countVerify =
        page?.countForStatus(ReportStatus.pendingVerification) ?? 0;
    final countResolved = page?.countForStatus(ReportStatus.resolved) ?? 0;

    final chips = [
      (_FeedFilter.all, '${AppStrings.statusAll} ($totalAll)'),
      (
        _FeedFilter.inProgress,
        '${AppStrings.statusInProgress} ($countInProgress)'
      ),
      (_FeedFilter.pendingVerification, 'Chờ nghiệm thu ($countVerify)'),
      (_FeedFilter.resolved, '${AppStrings.statusResolved} ($countResolved)'),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (value, label) = chips[index];
          final selected = _filter == value;
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            selectedColor: CitizenPalette.primaryEmerald,
            backgroundColor: CitizenPalette.card(context),
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : context.primaryTextColor,
            ),
            shape: const StadiumBorder(),
            side: BorderSide(
              color: selected
                  ? CitizenPalette.primaryEmerald
                  : CitizenPalette.border(context),
            ),
            onSelected: (_) => setState(() => _filter = value),
          );
        },
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.isSelected,
    required this.onTap,
  });

  final FeedReport report;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg) = switch (report.status) {
      ReportStatus.resolved || ReportStatus.closed => (
          CitizenPalette.resolvedBg,
          CitizenPalette.resolvedFg,
        ),
      ReportStatus.pendingVerification || ReportStatus.pending => (
          CitizenPalette.pendingBg,
          CitizenPalette.pendingFg,
        ),
      _ => (
          CitizenPalette.progressBg,
          CitizenPalette.progressFg,
        ),
    };

    final iconColor = report.isUrgent ? AppColors.rambutan100 : badgeFg;

    return Material(
      color: CitizenPalette.card(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? CitizenPalette.primaryEmerald
                  : CitizenPalette.border(context),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ReportThumbnail(
                      url: report.thumbnailUrl,
                      fallbackIcon: report.isUrgent
                          ? Icons.warning_amber_rounded
                          : Icons.location_city_rounded,
                      fallbackColor: iconColor,
                      iconSize: 32,
                    ),
                    if (report.isUrgent)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: AppColors.rambutan100,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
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
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      report.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: context.secondaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${report.timeAgoLabel} · ${report.categoryName ?? report.wardName ?? 'Quy Nhơn'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: context.secondaryTextColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            report.status.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: badgeFg,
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
    );
  }
}
