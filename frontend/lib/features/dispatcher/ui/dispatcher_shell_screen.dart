import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../../authentication/ui/view_model/authentication_view_model.dart';
import '../../news/provider/news_providers.dart';
import '../../profile/ui/profile_screen.dart';
import 'admin_management_screen.dart';
import 'dispatcher_dashboard_screen.dart';
import 'moderation_queue_screen.dart';
import 'view_model/dispatcher_providers.dart';
import 'widgets/dispatcher_theme.dart';

class DispatcherShellScreen extends ConsumerStatefulWidget {
  const DispatcherShellScreen({super.key});

  @override
  ConsumerState<DispatcherShellScreen> createState() =>
      _DispatcherShellScreenState();
}

class _DispatcherShellScreenState extends ConsumerState<DispatcherShellScreen> {
  int _currentIndex = 0;
  int _moderationInitialTab = 0;

  void _navigateTo(int index, {int? moderationTab}) {
    setState(() {
      _currentIndex = index;
      if (moderationTab != null) {
        _moderationInitialTab = moderationTab;
      }
    });
  }

  void _refreshActive() {
    ref.invalidate(dispatcherDashboardProvider);
    ref.invalidate(pendingReportsProvider);
    ref.invalidate(verificationReportsProvider);
    ref.invalidate(dispatcherAgenciesProvider);
    ref.invalidate(dispatcherCategoriesProvider);
    ref.invalidate(dispatcherUsersProvider);
    ref.invalidate(newsListProvider);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1024;
    final isTablet = width >= 720 && width < 1024;
    final isWide = isDesktop || isTablet;

    final pendingCount =
        ref.watch(pendingReportsProvider).asData?.value.length ?? 0;
    final verifyCount =
        ref.watch(verificationReportsProvider).asData?.value.length ?? 0;
    final moderationTotal = pendingCount + verifyCount;
    final currentUser = ref.watch(authViewModelProvider).asData?.value.user;

    final screens = [
      DispatcherDashboardScreen(
        onOpenModeration: (tab) => _navigateTo(1, moderationTab: tab),
      ),
      ModerationQueueScreen(
        key: ValueKey('moderation_tab_$_moderationInitialTab'),
        initialTab: _moderationInitialTab,
      ),
      const AdminManagementScreen(),
      const ProfileScreen(),
    ];

    final navItems = [
      const _NavItemData(
        label: AppStrings.navDashboard,
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      _NavItemData(
        label: AppStrings.navModeration,
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check_rounded,
        badgeCount: moderationTotal > 0 ? moderationTotal : null,
      ),
      const _NavItemData(
        label: AppStrings.navManagement,
        icon: Icons.admin_panel_settings_outlined,
        selectedIcon: Icons.admin_panel_settings_rounded,
      ),
      const _NavItemData(
        label: AppStrings.profile,
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ];

    final sectionTitles = const [
      AppStrings.dispatcherDashboardTitle,
      AppStrings.moderationQueueTitle,
      AppStrings.adminManagementTitle,
      AppStrings.profile,
    ];

    final sectionSubtitles = const [
      'Theo dõi KPI toàn thành phố và hiệu suất 6 đơn vị xử lý',
      'Tiếp nhận phản ánh mới, cảnh báo trùng vị trí và nghiệm thu hiện trường',
      'Quản lý danh mục sự cố, đơn vị xử lý và tài khoản cán bộ',
      'Thông tin cá nhân, giao diện và bảo mật tài khoản',
    ];

    final scopedTheme = DispatcherPalette.scopedTheme(context);

    return Theme(
      data: scopedTheme,
      child: Builder(
        builder: (themedCtx) {
          if (isWide) {
            return Scaffold(
              backgroundColor: DispatcherPalette.canvas(themedCtx),
              body: Row(
                children: [
                  _DispatcherSidebar(
                    extended: isDesktop,
                    items: navItems,
                    selectedIndex: _currentIndex,
                    onSelect: (i) => _navigateTo(i),
                    userName: currentUser?.fullName ?? 'Điều phối viên',
                    userEmail: currentUser?.email ??
                        currentUser?.phone ??
                        'dispatcher@iquynhon.vn',
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: DispatcherPalette.border(themedCtx),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _DispatcherTopHeader(
                          title: sectionTitles[_currentIndex],
                          subtitle: sectionSubtitles[_currentIndex],
                          onRefresh: _refreshActive,
                          userName: currentUser?.fullName ?? 'Điều phối viên',
                        ),
                        Expanded(
                          child: IndexedStack(
                            index: _currentIndex,
                            children: screens,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return Scaffold(
            backgroundColor: DispatcherPalette.canvas(themedCtx),
            body: IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                color: DispatcherPalette.surface(themedCtx),
                border: Border(
                  top: BorderSide(color: DispatcherPalette.border(themedCtx)),
                ),
              ),
              child: NavigationBar(
                selectedIndex: _currentIndex,
                backgroundColor: DispatcherPalette.surface(themedCtx),
                indicatorColor: DispatcherPalette.blueTint(themedCtx),
                onDestinationSelected: (index) => _navigateTo(index),
                destinations: navItems.map((item) {
                  Widget icon = Icon(item.icon);
                  Widget selectedIcon = Icon(
                    item.selectedIcon,
                    color: DispatcherPalette.primaryBlue,
                  );
                  if (item.badgeCount != null) {
                    icon = Badge.count(
                      count: item.badgeCount!,
                      backgroundColor: DispatcherPalette.danger,
                      child: icon,
                    );
                    selectedIcon = Badge.count(
                      count: item.badgeCount!,
                      backgroundColor: DispatcherPalette.danger,
                      child: selectedIcon,
                    );
                  }
                  return NavigationDestination(
                    icon: icon,
                    selectedIcon: selectedIcon,
                    label: item.label,
                  );
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int? badgeCount;
}

class _DispatcherSidebar extends StatelessWidget {
  const _DispatcherSidebar({
    required this.extended,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.userName,
    required this.userEmail,
  });

  final bool extended;
  final List<_NavItemData> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final String userName;
  final String userEmail;

  @override
  Widget build(BuildContext context) {
    final initials = userName.trim().isNotEmpty
        ? userName
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((w) => w[0].toUpperCase())
            .join()
        : 'ĐP';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: extended ? 248 : 76,
      color: DispatcherPalette.surface(context),
      child: Column(
        children: [
          // Brand header
          Container(
            height: 68,
            padding: EdgeInsets.symmetric(horizontal: extended ? 18 : 16),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: DispatcherPalette.border(context)),
              ),
            ),
            child: Row(
              mainAxisAlignment: extended
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        DispatcherPalette.primaryBlue,
                        DispatcherPalette.skyBlue,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.location_city_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                if (extended) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'iQuyNhon',
                          style: AppTheme.title16.copyWith(
                            color: DispatcherPalette.textPrimary(context),
                            height: 1.1,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Trung tâm Điều phối',
                          style: AppTheme.body12.copyWith(
                            color: DispatcherPalette.primaryBlue,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Menu items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
              children: [
                if (extended)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                    child: Text(
                      'ĐIỀU HƯỚNG',
                      style: AppTheme.title10.copyWith(
                        color: DispatcherPalette.textSecondary(context),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                for (var i = 0; i < items.length; i++)
                  _SidebarTile(
                    item: items[i],
                    extended: extended,
                    selected: i == selectedIndex,
                    onTap: () => onSelect(i),
                  ),
              ],
            ),
          ),

          // Bottom user summary
          Container(
            padding: EdgeInsets.all(extended ? 14 : 12),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: DispatcherPalette.border(context)),
              ),
            ),
            child: Row(
              mainAxisAlignment: extended
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: DispatcherPalette.blueTint(context),
                  child: Text(
                    initials,
                    style: AppTheme.title12.copyWith(
                      color: DispatcherPalette.primaryBlue,
                    ),
                  ),
                ),
                if (extended) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: AppTheme.title12.copyWith(
                            color: DispatcherPalette.textPrimary(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          userEmail,
                          style: AppTheme.body12.copyWith(
                            color: DispatcherPalette.textSecondary(context),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatefulWidget {
  const _SidebarTile({
    required this.item,
    required this.extended,
    required this.selected,
    required this.onTap,
  });

  final _NavItemData item;
  final bool extended;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SidebarTile> createState() => _SidebarTileState();
}

class _SidebarTileState extends State<_SidebarTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final bgColor = selected
        ? DispatcherPalette.blueTint(context)
        : _hovered
            ? DispatcherPalette.surfaceAlt(context)
            : Colors.transparent;
    final fgColor = selected
        ? DispatcherPalette.primaryBlue
        : DispatcherPalette.textSecondary(context);

    final tile = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          margin: const EdgeInsets.only(bottom: 4),
          padding: EdgeInsets.symmetric(
            horizontal: widget.extended ? 12 : 0,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: widget.extended
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              Icon(
                selected ? widget.item.selectedIcon : widget.item.icon,
                color: fgColor,
                size: 20,
              ),
              if (widget.extended) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.item.label,
                    style: (selected ? AppTheme.title14 : AppTheme.label14)
                        .copyWith(color: fgColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (widget.item.badgeCount != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: selected
                          ? DispatcherPalette.primaryBlue
                          : DispatcherPalette.danger,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${widget.item.badgeCount}',
                      style: AppTheme.title10.copyWith(
                        color: Colors.white,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );

    if (!widget.extended) {
      return Tooltip(message: widget.item.label, child: tile);
    }
    return tile;
  }
}

class _DispatcherTopHeader extends StatelessWidget {
  const _DispatcherTopHeader({
    required this.title,
    required this.subtitle,
    required this.onRefresh,
    required this.userName,
  });

  final String title;
  final String subtitle;
  final VoidCallback onRefresh;
  final String userName;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: DispatcherPalette.surface(context),
        border: Border(
          bottom: BorderSide(color: DispatcherPalette.border(context)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.title18.copyWith(
                    color: DispatcherPalette.textPrimary(context),
                    height: 1.15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: AppTheme.body12.copyWith(
                    color: DispatcherPalette.textSecondary(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const DispatcherStatusBadge(
            label: 'Trực tuyến',
            color: DispatcherPalette.success,
            showDot: true,
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text(AppStrings.refresh),
          ),
        ],
      ),
    );
  }
}
