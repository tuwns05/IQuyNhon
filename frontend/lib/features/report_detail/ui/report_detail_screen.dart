import 'package:flutter/material.dart';

import '../../../constants/app_strings.dart';
import '../../../constants/domain_enums.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';

class ReportDetailScreen extends StatelessWidget {
  const ReportDetailScreen({
    super.key,
    required this.reportId,
  });

  final String reportId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.reportDetailTitle, style: AppTheme.title20),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.secondaryWidgetColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.dividerColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mã phản ánh: #$reportId',
                  style: AppTheme.title18,
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.reportDetailPlaceholderDesc,
                  style: AppTheme.body14.copyWith(
                    color: context.secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            AppStrings.reportTimelineTitle,
            style: AppTheme.title16,
          ),
          const SizedBox(height: 8),
          ...ReportStatus.values.map(
            (status) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.circle_outlined,
                    size: 16,
                    color: AppColors.blueberry100,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      status.label,
                      style: AppTheme.body14,
                    ),
                  ),
                  Text(
                    status.apiValue,
                    style: AppTheme.label12.copyWith(
                      color: context.secondaryTextColor,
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
}
