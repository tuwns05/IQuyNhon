import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/app_theme.dart';
import '../../citizen/ui/widgets/quy_nhon_hero_header.dart';
import '../../profile/ui/profile_screen.dart';
import '../model/agency_task_models.dart';
import '../provider/agency_task_providers.dart';
import 'assigned_tasks_screen.dart';
import 'field_operation_screen.dart';

class FieldOfficerShellScreen extends ConsumerStatefulWidget {
  const FieldOfficerShellScreen({
    super.key,
    this.enableMapTiles = true,
  });

  final bool enableMapTiles;

  @override
  ConsumerState<FieldOfficerShellScreen> createState() =>
      _FieldOfficerShellScreenState();
}

class _FieldOfficerShellScreenState
    extends ConsumerState<FieldOfficerShellScreen> {
  int _currentIndex = 0;

  AgencyTaskItem? _resolveSelectedTask() {
    final selectedId = ref.watch(selectedTaskIdProvider);
    if (selectedId == null) return null;

    final items = ref.watch(agencyTasksProvider).asData?.value.items;
    if (items != null) {
      for (final item in items) {
        if (item.id == selectedId) return item;
      }
    }

    final snapshot = ref.watch(selectedTaskSnapshotProvider);
    if (snapshot != null && snapshot.id == selectedId) return snapshot;
    return null;
  }

  void _openTask(AgencyTaskItem task) {
    ref.read(selectedTaskIdProvider.notifier).select(task.id);
    ref.read(selectedTaskSnapshotProvider.notifier).setTask(task);
    setState(() => _currentIndex = 1);
  }

  void _goToTasksTab() {
    setState(() => _currentIndex = 0);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 840;
    final extended = width >= 1100;

    final selectedTask = _resolveSelectedTask();
    final unackCount =
        ref.watch(agencyTasksProvider).asData?.value.summary.unacknowledged ??
            0;

    final screens = [
      AssignedTasksScreen(onTaskSelected: _openTask),
      FieldOperationScreen(
        selectedTask: selectedTask,
        onSelectTaskTab: _goToTasksTab,
        enableMapTiles: widget.enableMapTiles,
      ),
      const ProfileScreen(),
    ];

    Widget taskIcon(IconData icon, {Color? color}) {
      final base = Icon(icon, color: color);
      if (unackCount <= 0) return base;
      return Badge.count(
        count: unackCount,
        backgroundColor: const Color(0xFFD97706),
        child: base,
      );
    }

    if (isWide) {
      return Scaffold(
        backgroundColor: CitizenPalette.canvas(context),
        body: Row(
          children: [
            NavigationRail(
              extended: extended,
              selectedIndex: _currentIndex,
              backgroundColor: CitizenPalette.card(context),
              indicatorColor: CitizenPalette.resolvedBg,
              onDestinationSelected: (index) =>
                  setState(() => _currentIndex = index),
              leading: Padding(
                padding: EdgeInsets.fromLTRB(
                  extended ? 12 : 0,
                  12,
                  extended ? 12 : 0,
                  16,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: CitizenPalette.primaryEmerald,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.engineering_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    if (extended) ...[
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'iQuyNhon',
                            style: AppTheme.title16.copyWith(height: 1.1),
                          ),
                          Text(
                            'Cán bộ hiện trường',
                            style: AppTheme.body12.copyWith(
                              color: CitizenPalette.primaryEmerald,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: taskIcon(Icons.task_outlined),
                  selectedIcon: taskIcon(
                    Icons.task_rounded,
                    color: CitizenPalette.primaryEmerald,
                  ),
                  label: const Text('Công việc'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.engineering_outlined),
                  selectedIcon: Icon(
                    Icons.engineering_rounded,
                    color: CitizenPalette.primaryEmerald,
                  ),
                  label: Text('Hiện trường'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(
                    Icons.person_rounded,
                    color: CitizenPalette.primaryEmerald,
                  ),
                  label: Text('Tài khoản'),
                ),
              ],
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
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
      backgroundColor: CitizenPalette.canvas(context),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: CitizenPalette.card(context),
        indicatorColor: CitizenPalette.resolvedBg,
        onDestinationSelected: (index) =>
            setState(() => _currentIndex = index),
        destinations: [
          NavigationDestination(
            icon: taskIcon(Icons.task_outlined),
            selectedIcon: taskIcon(
              Icons.task_rounded,
              color: CitizenPalette.primaryEmerald,
            ),
            label: 'Công việc',
          ),
          const NavigationDestination(
            icon: Icon(Icons.engineering_outlined),
            selectedIcon: Icon(
              Icons.engineering_rounded,
              color: CitizenPalette.primaryEmerald,
            ),
            label: 'Hiện trường',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(
              Icons.person_rounded,
              color: CitizenPalette.primaryEmerald,
            ),
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }
}
