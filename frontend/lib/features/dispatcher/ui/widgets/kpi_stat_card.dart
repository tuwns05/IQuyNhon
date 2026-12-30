import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import 'dispatcher_theme.dart';

class KpiStatCard extends StatelessWidget {
  const KpiStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DispatcherCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: DispatcherPalette.tint(context, color),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const Spacer(),
              if (onTap != null)
                Icon(
                  Icons.arrow_outward_rounded,
                  size: 16,
                  color: DispatcherPalette.textSecondary(context)
                      .withValues(alpha: 0.65),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$value',
            style: AppTheme.title24.copyWith(
              color: DispatcherPalette.textPrimary(context),
              fontSize: 28,
              height: 1.05,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.subtitle14.copyWith(
              color: DispatcherPalette.textSecondary(context),
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            DispatcherStatusBadge(label: subtitle!, color: color),
          ],
        ],
      ),
    );
  }
}
