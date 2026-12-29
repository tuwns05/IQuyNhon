import 'package:flutter/material.dart';

import '../../../../constants/app_strings.dart';
import '../../../../theme/app_theme.dart';
import '../../model/dispatcher_models.dart';
import 'dispatcher_theme.dart';

class DuplicateWarningBanner extends StatefulWidget {
  const DuplicateWarningBanner({
    super.key,
    required this.duplicates,
  });

  final List<NearbyDuplicateReport> duplicates;

  @override
  State<DuplicateWarningBanner> createState() => _DuplicateWarningBannerState();
}

class _DuplicateWarningBannerState extends State<DuplicateWarningBanner> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.duplicates.isEmpty) return const SizedBox.shrink();

    const warningColor = DispatcherPalette.warning;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: DispatcherPalette.tint(context, warningColor),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: warningColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  const Icon(
                    Icons.layers_outlined,
                    color: warningColor,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${AppStrings.duplicateWarningTitle}: ${widget.duplicates.length} ${AppStrings.duplicateWarningSuffix}',
                      style: AppTheme.title12.copyWith(color: warningColor),
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: warningColor,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                children: widget.duplicates
                    .map(
                      (dup) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: DispatcherPalette.surface(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: warningColor.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '#${dup.id} · ${dup.title}',
                                    style: AppTheme.title12.copyWith(
                                      color: DispatcherPalette.textPrimary(
                                          context),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${dup.address} · ${dup.statusLabel}',
                                    style: AppTheme.body12.copyWith(
                                      color: DispatcherPalette.textSecondary(
                                          context),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            DispatcherStatusBadge(
                              label: '${dup.distanceMeters}m',
                              color: warningColor,
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}
