import 'package:flutter/material.dart';

import '../../../constants/app_strings.dart';
import '../../../extensions/build_context_extension.dart';
import '../../common/ui/widgets/quy_nhon_map_view.dart';
import '../model/community_report_preview.dart';
import 'fullscreen_map_screen.dart';
import 'widgets/quy_nhon_hero_header.dart';

/// Citizen home screen modeled after Mockup 2 (`iGiaLai`):
/// - Scenic hero banner with search bar
/// - "Bản đồ tiện ích & dịch vụ" preview card — tapping opens [FullScreenMapScreen]
/// - 4 quick utility pills (`Y tế`, `Giao thông`, `Hành chính`, `Phản ánh`)
/// - "Bản tin" card with latest Quy Nhon updates
/// Adapts to a 2-column centered layout on Web / Desktop (`>= 840px`).
class CitizenHomeScreen extends StatefulWidget {
  const CitizenHomeScreen({
    super.key,
    required this.onOpenReportsTab,
    this.enableMapTiles = true,
  });

  final VoidCallback onOpenReportsTab;
  final bool enableMapTiles;

  @override
  State<CitizenHomeScreen> createState() => _CitizenHomeScreenState();
}

class _CitizenHomeScreenState extends State<CitizenHomeScreen> {
  String _searchQuery = '';

  List<CommunityNewsItem> get _filteredNews {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return kSampleQuyNhonNews;
    return kSampleQuyNhonNews
        .where(
          (item) =>
              item.title.toLowerCase().contains(q) ||
              item.tag.toLowerCase().contains(q),
        )
        .toList();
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

  List<ReportMapPin> _previewPins() {
    return kSampleQuyNhonReports
        .map(
          (r) => ReportMapPin(
            id: r.id,
            position: r.position,
            title: r.title,
            isUrgent: r.isUrgent,
            isResolved: r.status == PreviewReportStatus.resolved,
            onTap: _openFullScreenMap,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 840;

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      body: isWide ? _buildWebLayout(context) : _buildMobileLayout(context),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              QuyNhonHeroHeader(
                searchHint: AppStrings.searchHomeHint,
                onSearchChanged: (value) =>
                    setState(() => _searchQuery = value),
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
                child: _buildMapCard(context, height: 186, interactive: false),
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: _buildNewsCard(context),
          ),
        ),
      ],
    );
  }

  Widget _buildWebLayout(BuildContext context) {
    return Column(
      children: [
        QuyNhonHeroHeader(
          searchHint: AppStrings.searchHomeHint,
          subtitle: AppStrings.brandHeaderSubtitle,
          height: 164,
          compact: true,
          onSearchChanged: (value) => setState(() => _searchQuery = value),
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
                          _buildNewsCard(context),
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
  }) {
    final pins = _previewPins();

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

  Widget _buildNewsCard(BuildContext context) {
    final news = _filteredNews;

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
          if (news.isEmpty)
            Padding(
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
            )
          else
            ...List.generate(news.length, (index) {
              final item = news[index];
              return Column(
                children: [
                  if (index > 0)
                    Divider(
                      height: 20,
                      color: CitizenPalette.border(context),
                    ),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => context.showInfoSnackBar(item.title),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: item.iconBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              item.icon,
                              color: item.tagColor,
                              size: 24,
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
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      item.timeAgo,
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
                                        color: item.tagBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        item.tag,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: item.tagColor,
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
        ],
      ),
    );
  }
}
