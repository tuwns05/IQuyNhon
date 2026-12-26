import 'package:flutter/material.dart';

import '../../../constants/app_strings.dart';
import '../../profile/ui/profile_screen.dart';
import 'community_feed_screen.dart';
import 'create_report_screen.dart';
import 'my_reports_screen.dart';

class CitizenShellScreen extends StatefulWidget {
  const CitizenShellScreen({super.key});

  @override
  State<CitizenShellScreen> createState() => _CitizenShellScreenState();
}

class _CitizenShellScreenState extends State<CitizenShellScreen> {
  int _currentIndex = 0;

  static const _screens = [
    CommunityFeedScreen(),
    MyReportsScreen(),
    CreateReportScreen(),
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
            icon: Icon(Icons.public_outlined),
            selectedIcon: Icon(Icons.public_rounded),
            label: AppStrings.navCommunityFeed,
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: AppStrings.navMyReports,
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: AppStrings.navCreateReport,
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
