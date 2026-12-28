import 'package:flutter/material.dart';

import '../../../constants/app_strings.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../theme/app_colors.dart';
import '../../profile/ui/profile_screen.dart';
import 'citizen_home_screen.dart';
import 'community_feed_screen.dart';
import 'create_report_screen.dart';
import 'my_reports_screen.dart';
import 'widgets/quy_nhon_hero_header.dart';

class CitizenShellScreen extends StatefulWidget {
  const CitizenShellScreen({
    super.key,
    this.enableMapTiles = true,
  });

  final bool enableMapTiles;

  @override
  State<CitizenShellScreen> createState() => _CitizenShellScreenState();
}

class _CitizenShellScreenState extends State<CitizenShellScreen> {
  int _currentIndex = 0;

  void _openEmergencyOrCreateSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: CitizenPalette.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  AppStrings.emergencySheetTitle,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.emergencySheetSubtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: sheetContext.secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: CitizenPalette.resolvedBg,
                  leading: const CircleAvatar(
                    backgroundColor: CitizenPalette.primaryEmerald,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.add_a_photo_rounded, size: 20),
                  ),
                  title: const Text(
                    AppStrings.createNewReportAction,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A4D39),
                    ),
                  ),
                  subtitle: const Text(
                    AppStrings.createNewReportSub,
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF1E6650),
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: CitizenPalette.primaryEmerald,
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CreateReportScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.9,
                  children: [
                    _HotlineButton(
                      label: AppStrings.hotline112,
                      onTap: () => sheetContext.tryLaunchUrl('tel:112'),
                    ),
                    _HotlineButton(
                      label: AppStrings.hotline113,
                      onTap: () => sheetContext.tryLaunchUrl('tel:113'),
                    ),
                    _HotlineButton(
                      label: AppStrings.hotline114,
                      onTap: () => sheetContext.tryLaunchUrl('tel:114'),
                    ),
                    _HotlineButton(
                      label: AppStrings.hotline115,
                      onTap: () => sheetContext.tryLaunchUrl('tel:115'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final screens = [
      CitizenHomeScreen(
        enableMapTiles: widget.enableMapTiles,
        onOpenReportsTab: () => setState(() => _currentIndex = 1),
      ),
      CommunityFeedScreen(enableMapTiles: widget.enableMapTiles),
      const MyReportsScreen(),
      const ProfileScreen(),
    ];

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) =>
                  setState(() => _currentIndex = index),
              labelType: NavigationRailLabelType.all,
              backgroundColor: CitizenPalette.card(context),
              indicatorColor: CitizenPalette.resolvedBg,
              leading: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 16),
                child: FloatingActionButton(
                  heroTag: 'citizen-rail-fab',
                  tooltip: AppStrings.navEmergencyCenter,
                  backgroundColor: CitizenPalette.primaryEmerald,
                  foregroundColor: Colors.white,
                  onPressed: _openEmergencyOrCreateSheet,
                  child: const Icon(Icons.phone_in_talk_rounded),
                ),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(
                    Icons.home_rounded,
                    color: CitizenPalette.primaryEmerald,
                  ),
                  label: Text(AppStrings.navHome),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.public_outlined),
                  selectedIcon: Icon(
                    Icons.public_rounded,
                    color: CitizenPalette.primaryEmerald,
                  ),
                  label: Text(AppStrings.navCommunityFeed),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(
                    Icons.assignment_rounded,
                    color: CitizenPalette.primaryEmerald,
                  ),
                  label: Text(AppStrings.navMyReports),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(
                    Icons.person_rounded,
                    color: CitizenPalette.primaryEmerald,
                  ),
                  label: Text(AppStrings.profile),
                ),
              ],
            ),
            VerticalDivider(
              width: 1,
              color: CitizenPalette.border(context),
            ),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: screens,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        heroTag: 'citizen-emergency-fab',
        tooltip: AppStrings.navEmergencyCenter,
        backgroundColor: CitizenPalette.primaryEmerald,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(
          side: BorderSide(color: Colors.white, width: 3),
        ),
        onPressed: _openEmergencyOrCreateSheet,
        child: const Icon(Icons.call_rounded, size: 28),
      ),
      bottomNavigationBar: BottomAppBar(
        color: CitizenPalette.card(context),
        elevation: 8,
        notchMargin: 8,
        shape: const CircularNotchedRectangle(),
        padding: EdgeInsets.zero,
        height: 68,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _BottomNavItem(
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
              label: AppStrings.navHome,
              selected: _currentIndex == 0,
              onTap: () => setState(() => _currentIndex = 0),
            ),
            _BottomNavItem(
              icon: Icons.public_outlined,
              selectedIcon: Icons.public_rounded,
              label: AppStrings.navCommunityFeed,
              selected: _currentIndex == 1,
              onTap: () => setState(() => _currentIndex = 1),
            ),
            const SizedBox(width: 56),
            _BottomNavItem(
              icon: Icons.assignment_outlined,
              selectedIcon: Icons.assignment_rounded,
              label: AppStrings.navMyReports,
              selected: _currentIndex == 2,
              onTap: () => setState(() => _currentIndex = 2),
            ),
            _BottomNavItem(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: AppStrings.profile,
              selected: _currentIndex == 3,
              onTap: () => setState(() => _currentIndex = 3),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? CitizenPalette.primaryEmerald
        : context.secondaryTextColor;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? selectedIcon : icon, color: color, size: 23),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HotlineButton extends StatelessWidget {
  const _HotlineButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.rambutan100,
        side: BorderSide(color: AppColors.rambutan100.withValues(alpha: 0.4)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      icon: const Icon(Icons.call_rounded, size: 16),
      label: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}
