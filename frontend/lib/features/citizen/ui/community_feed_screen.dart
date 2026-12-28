import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_strings.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../common/ui/widgets/quy_nhon_map_view.dart';
import '../model/community_report_preview.dart';
import 'fullscreen_map_screen.dart';
import 'widgets/quy_nhon_hero_header.dart';

enum _FeedFilter { all, pending, inProgress, resolved }

/// Community reports feed modeled after Mockup 1 (`iGiaLai`):
/// - Scenic hero header with live search
/// - Status filter chips with live counts (`Tất cả (N)`, `Chờ duyệt (N)`, ...)
/// - Clean report cards with rounded thumbnail, address, category & status pill
/// Adapts to a 2-column list + live map split-view on Web / Desktop (`>= 840px`).
class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({
    super.key,
    this.enableMapTiles = true,
  });

  final bool enableMapTiles;

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  _FeedFilter _filter = _FeedFilter.all;
  String _searchQuery = '';
  CommunityReportPreview? _highlighted;

  List<CommunityReportPreview> get _filteredReports {
    final query = _searchQuery.trim().toLowerCase();
    return kSampleQuyNhonReports.where((report) {
      final statusMatch = switch (_filter) {
        _FeedFilter.all => true,
        _FeedFilter.pending => report.status == PreviewReportStatus.pending,
        _FeedFilter.inProgress =>
          report.status == PreviewReportStatus.inProgress,
        _FeedFilter.resolved => report.status == PreviewReportStatus.resolved,
      };
      if (!statusMatch) return false;
      if (query.isEmpty) return true;
      return report.title.toLowerCase().contains(query) ||
          report.address.toLowerCase().contains(query) ||
          report.categoryName.toLowerCase().contains(query) ||
          report.wardName.toLowerCase().contains(query);
    }).toList();
  }

  int _countFor(_FeedFilter filter) {
    return kSampleQuyNhonReports.where((r) {
      return switch (filter) {
        _FeedFilter.all => true,
        _FeedFilter.pending => r.status == PreviewReportStatus.pending,
        _FeedFilter.inProgress => r.status == PreviewReportStatus.inProgress,
        _FeedFilter.resolved => r.status == PreviewReportStatus.resolved,
      };
    }).length;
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

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final reports = _filteredReports;

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      body: isWide
          ? _buildWebSplitView(context, reports)
          : _buildMobileView(context, reports),
    );
  }

  Widget _buildMobileView(
    BuildContext context,
    List<CommunityReportPreview> reports,
  ) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: QuyNhonHeroHeader(
            searchHint: AppStrings.searchReportsHint,
            subtitle: AppStrings.brandHeaderSubtitle,
            height: 224,
            onSearchChanged: (value) => setState(() => _searchQuery = value),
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
            child: _buildStatusFilterChips(context),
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
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (reports.isEmpty)
          SliverFillRemaining(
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
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            sliver: SliverList.separated(
              itemCount: reports.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _ReportCard(
                report: reports[index],
                isSelected: false,
                onTap: () =>
                    context.push(Routes.reportDetailPath(reports[index].id)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWebSplitView(
    BuildContext context,
    List<CommunityReportPreview> reports,
  ) {
    final pins = reports
        .map(
          (r) => ReportMapPin(
            id: r.id,
            position: r.position,
            title: r.title,
            subtitle: r.wardName,
            isUrgent: r.isUrgent,
            isResolved: r.status == PreviewReportStatus.resolved,
            onTap: () => setState(() => _highlighted = r),
          ),
        )
        .toList();

    return Column(
      children: [
        QuyNhonHeroHeader(
          searchHint: AppStrings.searchReportsHint,
          subtitle: AppStrings.brandHeaderSubtitle,
          height: 152,
          compact: true,
          onSearchChanged: (value) => setState(() => _searchQuery = value),
          onNotificationTap: () => context.showInfoSnackBar(
            AppStrings.notificationsComingSoon,
          ),
          onGridTap: _openFullscreenMap,
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left column: filter chips + scrollable list
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
                      child: _buildStatusFilterChips(context),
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
                      child: reports.isEmpty
                          ? Center(
                              child: Text(
                                AppStrings.emptyReportsFiltered,
                                style: TextStyle(
                                  color: context.secondaryTextColor,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                              itemCount: reports.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = reports[index];
                                return _ReportCard(
                                  report: item,
                                  isSelected: _highlighted?.id == item.id,
                                  onTap: () => context.push(
                                    Routes.reportDetailPath(item.id),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              // Right column: synced live interactive map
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

  Widget _buildStatusFilterChips(BuildContext context) {
    final chips = [
      (_FeedFilter.all, '${AppStrings.statusAll} (${_countFor(_FeedFilter.all)})'),
      (
        _FeedFilter.pending,
        '${AppStrings.statusPending} (${_countFor(_FeedFilter.pending)})',
      ),
      (
        _FeedFilter.inProgress,
        '${AppStrings.statusInProgress} (${_countFor(_FeedFilter.inProgress)})',
      ),
      (
        _FeedFilter.resolved,
        '${AppStrings.statusResolved} (${_countFor(_FeedFilter.resolved)})',
      ),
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

  final CommunityReportPreview report;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg) = switch (report.status) {
      PreviewReportStatus.pending => (
          CitizenPalette.pendingBg,
          CitizenPalette.pendingFg,
        ),
      PreviewReportStatus.inProgress => (
          CitizenPalette.progressBg,
          CitizenPalette.progressFg,
        ),
      PreviewReportStatus.resolved => (
          CitizenPalette.resolvedBg,
          CitizenPalette.resolvedFg,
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
                  color: report.thumbnailBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(report.icon, color: iconColor, size: 32),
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
                            '${report.timeAgo} · ${report.categoryName}',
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
