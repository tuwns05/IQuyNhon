import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../model/dispatcher_models.dart';
import 'view_model/dispatcher_providers.dart';
import 'widgets/agency_performance_card.dart';
import 'widgets/dispatcher_theme.dart';
import 'widgets/kpi_stat_card.dart';

class DispatcherDashboardScreen extends ConsumerWidget {
  const DispatcherDashboardScreen({
    super.key,
    this.onOpenModeration,
  });

  /// Callback to jump directly to the Moderation screen (tab 0 = Pending, 1 = Verification).
  final ValueChanged<int>? onOpenModeration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dispatcherDashboardProvider);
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
                AppStrings.dispatcherDashboardTitle,
                style: AppTheme.title18.copyWith(
                  color: DispatcherPalette.textPrimary(context),
                ),
              ),
              actions: [
                IconButton(
                  tooltip: AppStrings.refresh,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () => ref.invalidate(dispatcherDashboardProvider),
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
      body: RefreshIndicator(
        color: DispatcherPalette.primaryBlue,
        onRefresh: () async {
          ref.invalidate(dispatcherDashboardProvider);
          await ref.read(dispatcherDashboardProvider.future);
        },
        child: dashboardAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(
              color: DispatcherPalette.primaryBlue,
            ),
          ),
          error: (error, _) => DispatcherErrorView(
            message: error.toString(),
            onRetry: () => ref.invalidate(dispatcherDashboardProvider),
            retryLabel: AppStrings.retry,
          ),
          data: (data) {
            final s = data.summary;
            return LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final horizontalPadding = width >= 840 ? 24.0 : 16.0;
                final kpiColumns = width >= 1120
                    ? 6
                    : width >= 720
                        ? 3
                        : 2;
                final kpiAspectRatio = width >= 1120
                    ? 1.05
                    : width >= 720
                        ? 1.45
                        : 1.18;
                final useTable = width >= 920;

                final kpiCards = [
                  KpiStatCard(
                    label: AppStrings.kpiTotalReports,
                    value: s.total,
                    icon: Icons.assignment_outlined,
                    color: DispatcherPalette.primaryBlue,
                    subtitle: s.rejected > 0
                        ? '${s.rejected} từ chối'
                        : null,
                  ),
                  KpiStatCard(
                    label: AppStrings.kpiPendingApproval,
                    value: s.pending,
                    icon: Icons.pending_actions_rounded,
                    color: DispatcherPalette.warning,
                    subtitle: s.duplicateFlagged > 0
                        ? '${s.duplicateFlagged} trùng vị trí'
                        : null,
                    onTap: onOpenModeration != null
                        ? () => onOpenModeration!(0)
                        : null,
                  ),
                  KpiStatCard(
                    label: AppStrings.kpiInProgress,
                    value: s.inProgress,
                    icon: Icons.engineering_outlined,
                    color: DispatcherPalette.skyBlue,
                    subtitle: s.reopened > 0 ? '${s.reopened} mở lại' : null,
                  ),
                  KpiStatCard(
                    label: AppStrings.kpiPendingVerification,
                    value: s.pendingVerification,
                    icon: Icons.fact_check_outlined,
                    color: DispatcherPalette.indigo,
                    onTap: onOpenModeration != null
                        ? () => onOpenModeration!(1)
                        : null,
                  ),
                  KpiStatCard(
                    label: AppStrings.kpiResolved,
                    value: s.completedTotal,
                    icon: Icons.check_circle_outline_rounded,
                    color: DispatcherPalette.success,
                  ),
                  KpiStatCard(
                    label: AppStrings.kpiOverdue,
                    value: s.overdue,
                    icon: Icons.warning_amber_rounded,
                    color: DispatcherPalette.danger,
                  ),
                ];

                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1360),
                    child: ListView(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                        vertical: 20,
                      ),
                      children: [
                        if (s.urgentPending > 0 || s.duplicateFlagged > 0) ...[
                          _PriorityAlertBanner(
                            urgentPending: s.urgentPending,
                            duplicateFlagged: s.duplicateFlagged,
                            onAction: onOpenModeration != null
                                ? () => onOpenModeration!(0)
                                : null,
                          ),
                          const SizedBox(height: 16),
                        ],
                        GridView.count(
                          crossAxisCount: kpiColumns,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: kpiAspectRatio,
                          children: kpiCards,
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppStrings.agencyPerformanceTitle,
                                    style: AppTheme.title18.copyWith(
                                      color: DispatcherPalette.textPrimary(
                                          context),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'So sánh khối lượng xử lý, phản ánh quá hạn và tỷ lệ hoàn thành đúng hạn',
                                    style: AppTheme.body12.copyWith(
                                      color: DispatcherPalette.textSecondary(
                                          context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (useTable)
                              DispatcherStatusBadge(
                                label: '${data.agencies.length} đơn vị',
                                color: DispatcherPalette.primaryBlue,
                                icon: Icons.apartment_rounded,
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (useTable)
                          AgencyPerformanceTable(agencies: data.agencies)
                        else
                          _ResponsiveAgencyCards(
                            agencies: data.agencies,
                            columns: width >= 680 ? 2 : 1,
                          ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ResponsiveAgencyCards extends StatelessWidget {
  const _ResponsiveAgencyCards({
    required this.agencies,
    required this.columns,
  });

  final List<AgencyPerformanceStat> agencies;
  final int columns;

  @override
  Widget build(BuildContext context) {
    if (columns <= 1) {
      return Column(
        children: agencies
            .map((stat) => AgencyPerformanceCard(stat: stat))
            .toList(),
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < agencies.length; i += columns) {
      final rowItems = agencies.skip(i).take(columns).toList();
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var col = 0; col < columns; col++) ...[
              if (col > 0) const SizedBox(width: 12),
              Expanded(
                child: col < rowItems.length
                    ? AgencyPerformanceCard(stat: rowItems[col])
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    }
    return Column(children: rows);
  }
}

class _PriorityAlertBanner extends StatelessWidget {
  const _PriorityAlertBanner({
    required this.urgentPending,
    required this.duplicateFlagged,
    this.onAction,
  });

  final int urgentPending;
  final int duplicateFlagged;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: DispatcherPalette.tint(context, DispatcherPalette.danger),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: DispatcherPalette.danger.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: DispatcherPalette.danger.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: DispatcherPalette.danger,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Cần xử lý ưu tiên:',
                  style: AppTheme.title14.copyWith(
                    color: DispatcherPalette.textPrimary(context),
                  ),
                ),
                if (urgentPending > 0)
                  DispatcherStatusBadge(
                    label: '$urgentPending khẩn cấp chờ duyệt',
                    color: DispatcherPalette.danger,
                    filled: true,
                  ),
                if (duplicateFlagged > 0)
                  DispatcherStatusBadge(
                    label: '$duplicateFlagged cảnh báo trùng vị trí',
                    color: DispatcherPalette.warning,
                    icon: Icons.layers_outlined,
                  ),
              ],
            ),
          ),
          if (onAction != null) ...[
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: DispatcherPalette.primaryBlue,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
              label: const Text('Kiểm duyệt ngay'),
            ),
          ],
        ],
      ),
    );
  }
}
