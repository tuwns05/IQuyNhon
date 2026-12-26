import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '/constants/app_strings.dart';
import '/extensions/build_context_extension.dart';
import '/features/common/ui/widgets/common_header.dart';
import 'widgets/appearance_item.dart';

class AppearancesScreen extends ConsumerWidget {
  const AppearancesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: Column(
        children: [
          const CommonHeader(header: AppStrings.appearances),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                AppearanceItem(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedSettings01,
                    color: context.primaryTextColor,
                    size: 20,
                  ),
                  text: AppStrings.themeAuto,
                  value: ThemeMode.system,
                  isFirst: true,
                ),
                AppearanceItem(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedIdea,
                    color: context.primaryTextColor,
                    size: 20,
                  ),
                  text: AppStrings.themeLight,
                  value: ThemeMode.light,
                ),
                AppearanceItem(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedMoon02,
                    color: context.primaryTextColor,
                    size: 20,
                  ),
                  text: AppStrings.themeDark,
                  value: ThemeMode.dark,
                  isLast: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
