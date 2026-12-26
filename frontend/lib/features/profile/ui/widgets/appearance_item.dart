import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../features/common/ui/providers/app_theme_mode_provider.dart';
import '../../../../features/common/ui/widgets/material_ink_well.dart';
import '../../../../features/profile/ui/widgets/common_rounded_item.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';

class AppearanceItem extends ConsumerWidget {
  final Widget icon;
  final String text;
  final ThemeMode value;
  final bool isFirst;
  final bool isLast;

  const AppearanceItem({
    super.key,
    required this.icon,
    required this.text,
    required this.value,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode =
        ref.watch(appThemeModeProvider).value ?? ThemeMode.system;
    final isSelected = currentMode == value;

    return CommonRoundedItem(
      isFirst: isFirst,
      isLast: isLast,
      child: MaterialInkWell(
        onTap: () => ref.read(appThemeModeProvider.notifier).updateMode(value),
        child: Container(
          height: 56,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: isLast
                  ? BorderSide.none
                  : BorderSide(color: context.dividerColor),
            ),
          ),
          child: Row(
            children: [
              icon,
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  text,
                  style: AppTheme.body16,
                ),
              ),
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: isSelected
                    ? AppColors.blueberry100
                    : context.secondaryTextColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
