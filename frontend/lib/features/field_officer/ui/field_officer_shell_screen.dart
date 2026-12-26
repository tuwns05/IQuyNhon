import 'package:flutter/material.dart';

import '../../../constants/app_strings.dart';
import '../../profile/ui/profile_screen.dart';
import 'assigned_tasks_screen.dart';
import 'field_operation_screen.dart';

class FieldOfficerShellScreen extends StatefulWidget {
  const FieldOfficerShellScreen({super.key});

  @override
  State<FieldOfficerShellScreen> createState() =>
      _FieldOfficerShellScreenState();
}

class _FieldOfficerShellScreenState extends State<FieldOfficerShellScreen> {
  int _currentIndex = 0;

  static const _screens = [
    AssignedTasksScreen(),
    FieldOperationScreen(),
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
            icon: Icon(Icons.task_outlined),
            selectedIcon: Icon(Icons.task_rounded),
            label: AppStrings.navAssignedTasks,
          ),
          NavigationDestination(
            icon: Icon(Icons.engineering_outlined),
            selectedIcon: Icon(Icons.engineering_rounded),
            label: AppStrings.navFieldOperation,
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
