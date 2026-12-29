import 'package:flutter/material.dart';

import '../../../../constants/app_strings.dart';
import '../../../../theme/app_theme.dart';
import '../../model/dispatcher_models.dart';
import 'dispatcher_theme.dart';

Color agencyAccentColor(String code) {
  switch (code.toUpperCase()) {
    case 'ENV':
      return const Color(0xFF059669);
    case 'TRAFFIC':
      return DispatcherPalette.primaryBlue;
    case 'LIGHTING':
      return const Color(0xFFD97706);
    case 'WATER':
      return const Color(0xFF0284C7);
    case 'GREENERY':
      return const Color(0xFF16A34A);
    case 'URBAN_ORDER':
      return const Color(0xFF4F46E5);
    default:
      return DispatcherPalette.primaryBlue;
  }
}

IconData agencyIcon(String code) {
  switch (code.toUpperCase()) {
    case 'ENV':
      return Icons.recycling_rounded;
    case 'TRAFFIC':
      return Icons.traffic_rounded;
    case 'LIGHTING':
      return Icons.lightbulb_outline_rounded;
    case 'WATER':
      return Icons.water_drop_outlined;
    case 'GREENERY':
      return Icons.park_outlined;
    case 'URBAN_ORDER':
      return Icons.gavel_rounded;
    default:
      return Icons.apartment_rounded;
  }
}

Color onTimeRateColor(int rate) {
  if (rate >= 80) return DispatcherPalette.success;
  if (rate >= 50) return DispatcherPalette.warning;
  return DispatcherPalette.danger;
}

class AgencyPerformanceCard extends StatelessWidget {
  const AgencyPerformanceCard({
    super.key,
    required this.stat,
  });

  final AgencyPerformanceStat stat;

  @override
  Widget build(BuildContext context) {
    final accent = agencyAccentColor(stat.code);
    final rate = stat.onTimeRate.clamp(0, 100);
    final rateColor = onTimeRateColor(rate);

    return DispatcherCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: DispatcherPalette.tint(context, accent),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(agencyIcon(stat.code), color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stat.name,
                      style: AppTheme.title14.copyWith(
                        color: DispatcherPalette.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stat.hotline != null && stat.hotline!.isNotEmpty
                          ? '${stat.code} · Hotline ${stat.hotline}'
                          : stat.code,
                      style: AppTheme.body12.copyWith(
                        color: DispatcherPalette.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              DispatcherStatusBadge(
                label: '${AppStrings.onTimeRateLabel} $rate%',
                color: rateColor,
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: stat.completedTotal == 0 ? 0 : rate / 100.0,
              minHeight: 7,
              backgroundColor: DispatcherPalette.border(context),
              valueColor: AlwaysStoppedAnimation<Color>(rateColor),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: DispatcherPalette.surfaceAlt(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _MetricCell(
                  label: AppStrings.assignedLabel,
                  value: stat.totalAssigned,
                  color: DispatcherPalette.textPrimary(context),
                ),
                _MetricCell(
                  label: AppStrings.inProgressShortLabel,
                  value: stat.inProgress,
                  color: DispatcherPalette.primaryBlue,
                ),
                _MetricCell(
                  label: AppStrings.verificationShortLabel,
                  value: stat.pendingVerification,
                  color: DispatcherPalette.indigo,
                ),
                _MetricCell(
                  label: AppStrings.resolvedShortLabel,
                  value: stat.completedTotal,
                  color: DispatcherPalette.success,
                ),
                _MetricCell(
                  label: AppStrings.overdueShortLabel,
                  value: stat.overdue,
                  color: stat.overdue > 0
                      ? DispatcherPalette.danger
                      : DispatcherPalette.textSecondary(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: AppTheme.title16.copyWith(
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTheme.body12.copyWith(
            color: DispatcherPalette.textSecondary(context),
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

/// Professional side-by-side DataTable view for Desktop/Web dashboards.
class AgencyPerformanceTable extends StatelessWidget {
  const AgencyPerformanceTable({
    super.key,
    required this.agencies,
  });

  final List<AgencyPerformanceStat> agencies;

  @override
  Widget build(BuildContext context) {
    return DispatcherCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  dataRowMinHeight: 60,
                  dataRowMaxHeight: 68,
                  headingRowHeight: 46,
                  columns: const [
                    DataColumn(label: Text('ĐƠN VỊ PHỤ TRÁCH')),
                    DataColumn(label: Text('HOTLINE')),
                    DataColumn(label: Text('ĐÃ GIAO'), numeric: true),
                    DataColumn(label: Text('ĐANG XỬ LÝ'), numeric: true),
                    DataColumn(label: Text('CHỜ NGHIỆM THU'), numeric: true),
                    DataColumn(label: Text('HOÀN THÀNH'), numeric: true),
                    DataColumn(label: Text('QUÁ HẠN'), numeric: true),
                    DataColumn(label: Text('TỶ LỆ ĐÚNG HẠN')),
                  ],
                  rows: agencies.map((stat) {
                    final accent = agencyAccentColor(stat.code);
                    final rate = stat.onTimeRate.clamp(0, 100);
                    final rateColor = onTimeRateColor(rate);

                    return DataRow(
                      cells: [
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: DispatcherPalette.tint(context, accent),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Icon(
                                  agencyIcon(stat.code),
                                  size: 18,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stat.name,
                                    style: AppTheme.title14.copyWith(
                                      color: DispatcherPalette.textPrimary(
                                          context),
                                    ),
                                  ),
                                  Text(
                                    stat.code,
                                    style: AppTheme.body12.copyWith(
                                      color: DispatcherPalette.textSecondary(
                                          context),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        DataCell(
                          Text(
                            stat.hotline?.isNotEmpty == true
                                ? stat.hotline!
                                : '—',
                            style: AppTheme.body14.copyWith(
                              color: DispatcherPalette.textSecondary(context),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${stat.totalAssigned}',
                            style: AppTheme.title14.copyWith(
                              color: DispatcherPalette.textPrimary(context),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${stat.inProgress}',
                            style: AppTheme.subtitle14.copyWith(
                              color: DispatcherPalette.primaryBlue,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${stat.pendingVerification}',
                            style: AppTheme.subtitle14.copyWith(
                              color: DispatcherPalette.indigo,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${stat.completedTotal}',
                            style: AppTheme.subtitle14.copyWith(
                              color: DispatcherPalette.success,
                            ),
                          ),
                        ),
                        DataCell(
                          stat.overdue > 0
                              ? DispatcherStatusBadge(
                                  label: '${stat.overdue}',
                                  color: DispatcherPalette.danger,
                                )
                              : Text(
                                  '0',
                                  style: AppTheme.body14.copyWith(
                                    color: DispatcherPalette.textSecondary(
                                        context),
                                  ),
                                ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 150,
                            child: Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: stat.completedTotal == 0
                                          ? 0
                                          : rate / 100.0,
                                      minHeight: 7,
                                      backgroundColor:
                                          DispatcherPalette.border(context),
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                              rateColor),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 38,
                                  child: Text(
                                    '$rate%',
                                    textAlign: TextAlign.end,
                                    style: AppTheme.title12.copyWith(
                                      color: rateColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
