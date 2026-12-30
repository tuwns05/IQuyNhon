import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../model/dispatcher_models.dart';
import 'view_model/dispatcher_providers.dart';
import 'widgets/approve_report_sheet.dart';
import 'widgets/dispatcher_theme.dart';
import 'widgets/duplicate_warning_banner.dart';
import 'widgets/reject_report_sheet.dart';
import 'widgets/report_photo_viewer.dart';
import 'widgets/verify_report_sheet.dart';

enum _QueueQuickFilter { all, urgent, duplicate }

class ModerationQueueScreen extends ConsumerStatefulWidget {
  const ModerationQueueScreen({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  ConsumerState<ModerationQueueScreen> createState() =>
      _ModerationQueueScreenState();
}

class _ModerationQueueScreenState extends ConsumerState<ModerationQueueScreen> {
  late int _selectedTab;
  _QueueQuickFilter _quickFilter = _QueueQuickFilter.all;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(pendingReportsProvider);
    ref.invalidate(verificationReportsProvider);
    ref.invalidate(dispatcherDashboardProvider);
  }

  @override
  Widget build(BuildContext context) {
    final pendingAsync = ref.watch(pendingReportsProvider);
    final verificationAsync = ref.watch(verificationReportsProvider);
    final pendingCount = pendingAsync.asData?.value.length ?? 0;
    final verifyCount = verificationAsync.asData?.value.length ?? 0;
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return Scaffold(
      backgroundColor: DispatcherPalette.canvas(context),
      appBar: isWide
          ? null
          : AppBar(
              backgroundColor: DispatcherPalette.surface(context),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              title: Text(
                AppStrings.moderationQueueTitle,
                style: AppTheme.title18.copyWith(
                  color: DispatcherPalette.textPrimary(context),
                ),
              ),
              actions: [
                IconButton(
                  tooltip: AppStrings.refresh,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: _refreshAll,
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(
                  height: 1,
                  color: DispatcherPalette.border(context),
                ),
              ),
            ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Unified toolbar: segmented tabs + search + quick filters
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isWide ? 24 : 16,
                  18,
                  isWide ? 24 : 16,
                  12,
                ),
                child: isWide
                    ? Row(
                        children: [
                          DispatcherSegmentedTabs(
                            labels: const [
                              AppStrings.tabPendingReports,
                              AppStrings.tabVerificationReports,
                            ],
                            counts: [pendingCount, verifyCount],
                            selectedIndex: _selectedTab,
                            onChanged: (i) => setState(() => _selectedTab = i),
                          ),
                          const Spacer(),
                          SizedBox(
                            width: 320,
                            child: _buildSearchField(),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DispatcherSegmentedTabs(
                              labels: const [
                                AppStrings.tabPendingReports,
                                AppStrings.tabVerificationReports,
                              ],
                              counts: [pendingCount, verifyCount],
                              selectedIndex: _selectedTab,
                              onChanged: (i) =>
                                  setState(() => _selectedTab = i),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildSearchField(),
                        ],
                      ),
              ),
              if (_selectedTab == 0)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    isWide ? 24 : 16,
                    0,
                    isWide ? 24 : 16,
                    12,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _QuickFilterPill(
                          label: 'Tất cả',
                          selected: _quickFilter == _QueueQuickFilter.all,
                          onTap: () => setState(
                            () => _quickFilter = _QueueQuickFilter.all,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _QuickFilterPill(
                          label: 'Khẩn cấp',
                          icon: Icons.priority_high_rounded,
                          color: DispatcherPalette.danger,
                          selected: _quickFilter == _QueueQuickFilter.urgent,
                          onTap: () => setState(
                            () => _quickFilter = _QueueQuickFilter.urgent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _QuickFilterPill(
                          label: 'Cảnh báo trùng',
                          icon: Icons.layers_outlined,
                          color: DispatcherPalette.warning,
                          selected: _quickFilter == _QueueQuickFilter.duplicate,
                          onTap: () => setState(
                            () => _quickFilter = _QueueQuickFilter.duplicate,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: _selectedTab == 0
                    ? _PendingTabView(
                        quickFilter: _quickFilter,
                        onActionComplete: _refreshAll,
                      )
                    : _VerificationTabView(onActionComplete: _refreshAll),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: AppStrings.searchModerationHint,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () {
                  _searchController.clear();
                  ref.read(moderationSearchProvider.notifier).update('');
                  setState(() {});
                },
              )
            : null,
        isDense: true,
      ),
      onChanged: (value) {
        ref.read(moderationSearchProvider.notifier).update(value);
        setState(() {});
      },
    );
  }
}

class _QuickFilterPill extends StatelessWidget {
  const _QuickFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color = DispatcherPalette.primaryBlue,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? DispatcherPalette.tint(context, color)
                : DispatcherPalette.surface(context),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.55)
                  : DispatcherPalette.border(context),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected
                      ? color
                      : DispatcherPalette.textSecondary(context),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: AppTheme.title12.copyWith(
                  color: selected
                      ? color
                      : DispatcherPalette.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingTabView extends ConsumerWidget {
  const _PendingTabView({
    required this.quickFilter,
    required this.onActionComplete,
  });

  final _QueueQuickFilter quickFilter;
  final VoidCallback onActionComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(pendingReportsProvider);
    final agenciesAsync = ref.watch(dispatcherAgenciesProvider);

    return RefreshIndicator(
      color: DispatcherPalette.primaryBlue,
      onRefresh: () async {
        ref.invalidate(pendingReportsProvider);
        ref.invalidate(dispatcherAgenciesProvider);
        await ref.read(pendingReportsProvider.future);
      },
      child: reportsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: DispatcherPalette.primaryBlue,
          ),
        ),
        error: (err, _) => DispatcherErrorView(
          message: err.toString(),
          onRetry: () => ref.invalidate(pendingReportsProvider),
          retryLabel: AppStrings.retry,
        ),
        data: (allReports) {
          final reports = allReports.where((r) {
            if (quickFilter == _QueueQuickFilter.urgent) return r.isUrgent;
            if (quickFilter == _QueueQuickFilter.duplicate) {
              return r.hasDuplicates;
            }
            return true;
          }).toList();

          if (reports.isEmpty) {
            return const DispatcherEmptyView(
              icon: Icons.inbox_outlined,
              title: AppStrings.emptyPendingQueue,
              subtitle: 'Thử xóa bộ lọc hoặc bấm Làm mới để cập nhật danh sách.',
            );
          }

          final agencies = agenciesAsync.asData?.value ?? const <AgencyItem>[];
          return _ResponsivePairedList(
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final report = reports[index];
              return _PendingReportCard(
                report: report,
                onApprove: () async {
                  final list = agencies.isNotEmpty
                      ? agencies
                      : await ref.read(dispatcherAgenciesProvider.future);
                  if (!context.mounted) return;
                  final ok = await showApproveReportSheet(
                    context,
                    report: report,
                    agencies: list,
                  );
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(AppStrings.approveReportSuccess),
                      ),
                    );
                    onActionComplete();
                  }
                },
                onReject: () async {
                  final ok = await showRejectReportSheet(
                    context,
                    report: report,
                  );
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(AppStrings.rejectReportSuccess),
                      ),
                    );
                    onActionComplete();
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _PendingReportCard extends StatelessWidget {
  const _PendingReportCard({
    required this.report,
    required this.onApprove,
    required this.onReject,
  });

  final DispatcherReportItem report;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return DispatcherCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      borderColor: report.isUrgent
          ? DispatcherPalette.danger.withValues(alpha: 0.45)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DispatcherStatusBadge(
                label: '#${report.id}',
                color: DispatcherPalette.textSecondary(context),
              ),
              const SizedBox(width: 6),
              DispatcherStatusBadge(
                label: report.categoryName ?? 'Khác',
                color: DispatcherPalette.primaryBlue,
              ),
              if (report.isUrgent) ...[
                const SizedBox(width: 6),
                const DispatcherStatusBadge(
                  label: AppStrings.reportUrgentBadge,
                  color: DispatcherPalette.danger,
                  filled: true,
                ),
              ],
              const Spacer(),
              Text(
                _formatDateTime(report.createdAt),
                style: AppTheme.body12.copyWith(
                  color: DispatcherPalette.textSecondary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            report.title,
            style: AppTheme.title16.copyWith(
              color: DispatcherPalette.textPrimary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            report.description,
            style: AppTheme.body14.copyWith(
              color: DispatcherPalette.textSecondary(context),
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: DispatcherPalette.textSecondary(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  report.wardName != null && report.wardName!.isNotEmpty
                      ? '${report.address} · ${report.wardName}'
                      : report.address,
                  style: AppTheme.body12.copyWith(
                    color: DispatcherPalette.textSecondary(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (report.hasDuplicates)
            DuplicateWarningBanner(duplicates: report.duplicateReports),
          if (report.beforeImages.isNotEmpty) ...[
            const SizedBox(height: 12),
            ReportPhotoStrip(images: report.beforeImages, height: 80),
          ],
          const SizedBox(height: 14),
          Divider(height: 1, color: DispatcherPalette.border(context)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: DispatcherPalette.danger,
                    side: BorderSide(
                      color: DispatcherPalette.danger.withValues(alpha: 0.4),
                    ),
                  ),
                  onPressed: onReject,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text(AppStrings.rejectReport),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onApprove,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text(AppStrings.approveReport),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VerificationTabView extends ConsumerWidget {
  const _VerificationTabView({required this.onActionComplete});

  final VoidCallback onActionComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(verificationReportsProvider);

    return RefreshIndicator(
      color: DispatcherPalette.primaryBlue,
      onRefresh: () async {
        ref.invalidate(verificationReportsProvider);
        await ref.read(verificationReportsProvider.future);
      },
      child: reportsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: DispatcherPalette.primaryBlue,
          ),
        ),
        error: (err, _) => DispatcherErrorView(
          message: err.toString(),
          onRetry: () => ref.invalidate(verificationReportsProvider),
          retryLabel: AppStrings.retry,
        ),
        data: (reports) {
          if (reports.isEmpty) {
            return const DispatcherEmptyView(
              icon: Icons.fact_check_outlined,
              title: AppStrings.emptyVerificationQueue,
              subtitle: 'Tất cả kết quả do cán bộ gửi lên đã được nghiệm thu.',
            );
          }
          return _ResponsivePairedList(
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final report = reports[index];
              return _VerificationReportCard(
                report: report,
                onReview: () async {
                  final result = await showVerifyReportSheet(
                    context,
                    report: report,
                  );
                  if (result != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          result
                              ? AppStrings.verifyPassSuccess
                              : AppStrings.verifyReworkSuccess,
                        ),
                      ),
                    );
                    onActionComplete();
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _VerificationReportCard extends StatelessWidget {
  const _VerificationReportCard({
    required this.report,
    required this.onReview,
  });

  final DispatcherReportItem report;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return DispatcherCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DispatcherStatusBadge(
                label: '#${report.id}',
                color: DispatcherPalette.textSecondary(context),
              ),
              const SizedBox(width: 6),
              DispatcherStatusBadge(
                label: report.assignedAgencyName ?? 'Đơn vị xử lý',
                color: DispatcherPalette.indigo,
                icon: Icons.apartment_rounded,
              ),
              const Spacer(),
              const DispatcherStatusBadge(
                label: 'Chờ duyệt KQ',
                color: DispatcherPalette.success,
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            report.title,
            style: AppTheme.title16.copyWith(
              color: DispatcherPalette.textPrimary(context),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: DispatcherPalette.textSecondary(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  report.address,
                  style: AppTheme.body12.copyWith(
                    color: DispatcherPalette.textSecondary(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ReportPhotoStrip(
            label: AppStrings.afterPhotosLabel,
            images: report.afterImages,
            height: 92,
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: DispatcherPalette.border(context)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onReview,
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: const Text(AppStrings.verifySheetTitle),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResponsivePairedList extends StatelessWidget {
  const _ResponsivePairedList({
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 820;
        final horizontalPadding = isWide ? 24.0 : 16.0;

        if (!isWide) {
          return ListView.builder(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              4,
              horizontalPadding,
              24,
            ),
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          );
        }

        final rowCount = (itemCount + 1) ~/ 2;
        return ListView.builder(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            4,
            horizontalPadding,
            28,
          ),
          itemCount: rowCount,
          itemBuilder: (context, rowIndex) {
            final leftIndex = rowIndex * 2;
            final rightIndex = leftIndex + 1;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: itemBuilder(context, leftIndex)),
                const SizedBox(width: 16),
                Expanded(
                  child: rightIndex < itemCount
                      ? itemBuilder(context, rightIndex)
                      : const SizedBox.shrink(),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

String _formatDateTime(DateTime? dt) {
  if (dt == null) return '';
  final dd = dt.day.toString().padLeft(2, '0');
  final mm = dt.month.toString().padLeft(2, '0');
  final hh = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$dd/$mm $hh:$min';
}
