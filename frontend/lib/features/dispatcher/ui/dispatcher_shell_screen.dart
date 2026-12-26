import 'package:flutter/material.dart';

import '../../../constants/app_strings.dart';
import '../../profile/ui/profile_screen.dart';
import 'admin_management_screen.dart';
import 'dispatcher_dashboard_screen.dart';
import 'moderation_queue_screen.dart';

class DispatcherShellScreen extends StatefulWidget {
  const DispatcherShellScreen({super.key});

  @override
  State<DispatcherShellScreen> createState() => _DispatcherShellScreenState();
}

class _DispatcherShellScreenState extends State<DispatcherShellScreen> {
  int _currentIndex = 0;

  static const _screens = [
    DispatcherDashboardScreen(),
    ModerationQueueScreen(),
    AdminManagementScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics_rounded),
            label: AppStrings.navDashboard,
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check_rounded),
            label: AppStrings.navModeration,
          ),
          NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: Icon(Icons.admin_panel_settings_rounded),
            label: AppStrings.navManagement,
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: AppStrings.profile,
          ),
        ],
      ),
    );
  }
}
