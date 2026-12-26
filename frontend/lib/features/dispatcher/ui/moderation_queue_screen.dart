import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_strings.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../common/ui/widgets/primary_button.dart';

class ModerationQueueScreen extends StatelessWidget {
  const ModerationQueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.moderationQueueTitle, style: AppTheme.title20),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.fact_check_outlined,
              size: 64,
              color: AppColors.watermelon100,
            ),
            const SizedBox(height: 16),
            Text(
              AppStrings.moderationQueueTitle,
              style: AppTheme.title20,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.moderationQueueDesc,
              style: AppTheme.body14.copyWith(
                color: context.secondaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              text: AppStrings.viewSampleReport,
              onPressed: () => context.push(Routes.reportDetailPath('demo-001')),
            ),
          ],
        ),
      ),
    );
  }
}
