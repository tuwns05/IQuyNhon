import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../constants/app_strings.dart';
import '../../../constants/constants.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/global_loading.dart';
import '../../authentication/ui/view_model/authentication_view_model.dart';
import '../../common/ui/widgets/common_dialog.dart';
import 'widgets/avatar.dart';
import 'widgets/profile_item.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  void _loadPackageInfo() {
    PackageInfo.fromPlatform().then((info) {
      if (!mounted) return;
      setState(() => _version = info.version);
    }).catchError((error) {
      debugPrint('${Constants.tag} [ProfileScreen._loadPackageInfo] $error');
    });
  }

  void _confirmLogout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => CommonDialog(
        title: AppStrings.logOutTitle,
        content: AppStrings.logOutMessage,
        primaryButtonLabel: AppStrings.logOut,
        primaryButtonBackground: AppColors.rambutan100,
        secondaryButtonLabel: AppStrings.cancel,
        primaryButtonAction: () async {
          try {
            Global.showLoading(context);
            await ref.read(authViewModelProvider.notifier).logout();
          } finally {
            Global.hideLoading();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider.select((state) => state.user));
    final dangerousColor =
        context.isDarkMode ? AppColors.rambutan80 : AppColors.rambutan100;

    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          MediaQuery.paddingOf(context).top + 32,
          16,
          32,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: context.secondaryWidgetColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Avatar(),
                const SizedBox(height: 16),
                Text(
                  user?.fullName ?? AppStrings.defaultUserName,
                  style: AppTheme.title20,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                if (user != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.blueberry10,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      user.role.label,
                      style: AppTheme.label12.copyWith(
                        color: AppColors.blueberry100,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (user?.phone != null && user!.phone!.isNotEmpty)
                  Text(
                    user.phone!,
                    style: AppTheme.body14.copyWith(
                      color: context.secondaryTextColor,
                    ),
                  ),
                if (user?.email != null && user!.email!.isNotEmpty)
                  Text(
                    user.email!,
                    style: AppTheme.body14.copyWith(
                      color: context.secondaryTextColor,
                    ),
                  ),
                if (user?.managedWard != null && user!.managedWard!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${AppStrings.managedWardLabel}: ${user.managedWard}',
                      style: AppTheme.body12.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ),
                if (user?.agencyId != null && user!.agencyId!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${AppStrings.agencyLabel}: ${user.agencyId}',
                      style: AppTheme.body12.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(AppStrings.general, style: AppTheme.title18),
          ),
          const SizedBox(height: 8),
          ProfileItem(
            icon: HugeIcons.strokeRoundedIdea,
            text: AppStrings.appearances,
            isFirst: true,
            isLast: true,
            onTap: () => context.push(Routes.appearances),
          ),
          const SizedBox(height: 24),
          ProfileItem(
            icon: HugeIcons.strokeRoundedLogout01,
            text: AppStrings.logOut,
            textColor: dangerousColor,
            isFirst: true,
            isLast: true,
            isShowArrow: false,
            onTap: () => _confirmLogout(context),
          ),
          if (_version.isNotEmpty) ...[
            const SizedBox(height: 24),
            Center(
              child: Text(
                '${AppStrings.versionPrefix} $_version',
                style: AppTheme.body12.copyWith(
                  color: context.secondaryTextColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
