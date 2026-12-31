import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../citizen/ui/widgets/quy_nhon_hero_header.dart';
import '../model/agency_task_models.dart';
import '../provider/agency_task_providers.dart';
import '../repository/agency_task_repository.dart';
import 'widgets/task_badges.dart';

class AssignedTasksScreen extends ConsumerStatefulWidget {
  const AssignedTasksScreen({
    super.key,
    this.onTaskSelected,
  });

  final ValueChanged<AgencyTaskItem>? onTaskSelected;

  @override
  ConsumerState<AssignedTasksScreen> createState() =>
      _AssignedTasksScreenState();
}

class _AssignedTasksScreenState extends ConsumerState<AssignedTasksScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  final Set<int> _acknowledgingIds = <int>{};

  static const _statusFilters = <(String?, String)>[
    (null, 'Tất cả'),
    ('IN_PROGRESS', 'Đang xử lý'),
    ('PENDING_VERIFICATION', 'Chờ nghiệm thu'),
    ('REOPENED', 'Mở lại'),
    ('RESOLVED', 'Đã xử lý'),
  ];

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(agencyTaskSearchProvider);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      ref.read(agencyTaskSearchProvider.notifier).update(value.trim());
    });
    setState(() {});
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    ref.read(agencyTaskSearchProvider.notifier).update('');
    setState(() {});
  }

  Future<void> _refresh() async {
    ref.invalidate(agencyTasksProvider);
    try {
      await ref.read(agencyTasksProvider.future);
    } catch (_) {
      // Handled by AsyncValue error state
    }
  }

  Future<void> _quickAcknowledge(AgencyTaskItem task) async {
    if (_acknowledgingIds.contains(task.id)) return;
    setState(() => _acknowledgingIds.add(task.id));
    try {
      final updated =
          await ref.read(agencyTaskRepositoryProvider).acknowledgeTask(task.id);
      if (!mounted) return;
      final selectedId = ref.read(selectedTaskIdProvider);
      if (selectedId == task.id) {
        ref.read(selectedTaskSnapshotProvider.notifier).setTask(updated);
      }
      ref.invalidate(agencyTasksProvider);
      context.showSuccessSnackBar('Đã tiếp nhận nhiệm vụ #${task.id}');
    } catch (e) {
      if (!mounted) return;
      context.showErrorSnackBar('Không thể tiếp nhận nhiệm vụ: $e');
    } finally {
      if (mounted) {
        setState(() => _acknowledgingIds.remove(task.id));
      }
    }
  }

  void _handleSelectTask(AgencyTaskItem task) {
    ref.read(selectedTaskIdProvider.notifier).select(task.id);
    ref.read(selectedTaskSnapshotProvider.notifier).setTask(task);
    widget.onTaskSelected?.call(task);
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(agencyTasksProvider);
    final activeStatus = ref.watch(agencyTaskStatusFilterProvider);
    final selectedId = ref.watch(selectedTaskIdProvider);
    final summary =
        tasksAsync.asData?.value.summary ?? const AgencyTasksSummary();

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      appBar: AppBar(
        backgroundColor: CitizenPalette.card(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Danh sách công việc',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.title18.copyWith(color: context.primaryTextColor),
            ),
            Text(
              'Nhiệm vụ hiện trường được giao',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body12.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            color: CitizenPalette.border(context),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: CitizenPalette.primaryEmerald,
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _KpiSummaryStrip(summary: summary),
                    const SizedBox(height: 14),
                    _SearchField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      onClear: _clearSearch,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _statusFilters.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final (value, label) = _statusFilters[index];
                          final isSelected = activeStatus == value;
                          return ChoiceChip(
                            key: ValueKey('task-filter-${value ?? 'ALL'}'),
                            label: Text(label),
                            selected: isSelected,
                            onSelected: (_) => ref
                                .read(agencyTaskStatusFilterProvider.notifier)
                                .select(value),
                            selectedColor: CitizenPalette.primaryEmerald,
                            backgroundColor: CitizenPalette.card(context),
                            labelStyle: AppTheme.label12.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : context.primaryTextColor,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? CitizenPalette.primaryEmerald
                                  : CitizenPalette.border(context),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                            showCheckmark: false,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            tasksAsync.when(
              loading: () => const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(
                    color: CitizenPalette.primaryEmerald,
                  ),
                ),
              ),
              error: (error, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: _ErrorState(
                  message: error.toString(),
                  onRetry: _refresh,
                ),
              ),
              data: (page) {
                if (page.items.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyTasksState(
                      hasFilters: activeStatus != null ||
                          _searchController.text.trim().isNotEmpty,
                      onResetFilters: () {
                        ref
                            .read(agencyTaskStatusFilterProvider.notifier)
                            .select(null);
                        _clearSearch();
                      },
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: page.items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final task = page.items[index];
                      return _TaskCard(
                        key: ValueKey('task-card-${task.id}'),
                        task: task,
                        isSelected: selectedId == task.id,
                        isAcknowledging: _acknowledgingIds.contains(task.id),
                        onTap: () => _handleSelectTask(task),
                        onAcknowledge: () => _quickAcknowledge(task),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiSummaryStrip extends StatelessWidget {
  const _KpiSummaryStrip({required this.summary});

  final AgencyTasksSummary summary;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        label: 'Chưa tiếp nhận',
        count: summary.unacknowledged,
        color: const Color(0xFFD97706),
        bg: const Color(0xFFFFF4D6),
        icon: Icons.mark_email_unread_outlined,
        key: 'kpi-unacknowledged',
      ),
      (
        label: 'Đang xử lý',
        count: summary.inProgress,
        color: const Color(0xFF0369A1),
        bg: const Color(0xFFE0F2FE),
        icon: Icons.construction_rounded,
        key: 'kpi-in-progress',
      ),
      (
        label: 'Chờ nghiệm thu',
        count: summary.pendingVerification,
        color: const Color(0xFF6D28D9),
        bg: const Color(0xFFEDE9FE),
        icon: Icons.fact_check_outlined,
        key: 'kpi-pending-verification',
      ),
      (
        label: 'Quá hạn',
        count: summary.overdue,
        color: const Color(0xFFDC2626),
        bg: const Color(0xFFFEE2E2),
        icon: Icons.schedule_rounded,
        key: 'kpi-overdue',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useFourColumns = constraints.maxWidth >= 560;
        final crossAxisCount = useFourColumns ? 4 : 2;
        const spacing = 10.0;
        final itemWidth =
            (constraints.maxWidth - spacing * (crossAxisCount - 1)) /
                crossAxisCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items.map((item) {
            return SizedBox(
              width: itemWidth,
              child: Container(
                key: ValueKey(item.key),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CitizenPalette.card(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: CitizenPalette.border(context)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: item.bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, size: 18, color: item.color),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.count}',
                            style: AppTheme.title18.copyWith(
                              color: item.color,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            style: AppTheme.body12.copyWith(
                              color: context.secondaryTextColor,
                              fontSize: 11,
                              height: 1.15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CitizenPalette.card(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CitizenPalette.border(context)),
      ),
      child: TextField(
        key: const ValueKey('tasks-search-field'),
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppTheme.body14.copyWith(color: context.primaryTextColor),
        decoration: InputDecoration(
          hintText: 'Tìm theo tiêu đề, địa chỉ hoặc phường...',
          hintStyle: AppTheme.body14.copyWith(
            color: context.secondaryTextColor,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: context.secondaryTextColor,
            size: 20,
          ),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Xóa tìm kiếm',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: onClear,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    super.key,
    required this.task,
    required this.isSelected,
    required this.isAcknowledging,
    required this.onTap,
    required this.onAcknowledge,
  });

  final AgencyTaskItem task;
  final bool isSelected;
  final bool isAcknowledging;
  final VoidCallback onTap;
  final VoidCallback onAcknowledge;

  @override
  Widget build(BuildContext context) {
    final progressValue = (task.progressPercent.clamp(0, 100)) / 100.0;
    final progressColor = task.isOverdue
        ? const Color(0xFFDC2626)
        : CitizenPalette.primaryEmerald;

    return Material(
      color: CitizenPalette.card(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? CitizenPalette.primaryEmerald
                  : CitizenPalette.border(context),
              width: isSelected ? 1.8 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TaskThumbnail(
                    url: task.displayThumbnail,
                    isUrgent: task.isUrgent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Text(
                              '#${task.id}',
                              style: AppTheme.title12.copyWith(
                                color: CitizenPalette.primaryEmerald,
                              ),
                            ),
                            TaskBadge.status(task.statusEnum),
                            TaskBadge.priority(task.priorityEnum),
                            if (task.isUrgent) TaskBadge.urgent(),
                            if (task.isOverdue) TaskBadge.overdue(),
                            if (task.needsAcknowledge)
                              TaskBadge.unacknowledged(),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          task.title,
                          style: AppTheme.title16.copyWith(
                            color: context.primaryTextColor,
                            height: 1.25,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: context.secondaryTextColor,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      [
                        task.address,
                        if (task.wardName != null) task.wardName!,
                      ].where((s) => s.isNotEmpty).join(' • '),
                      style: AppTheme.body12.copyWith(
                        color: context.secondaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  if (task.categoryName != null)
                    _MetaItem(
                      icon: Icons.category_outlined,
                      text: task.categoryName!,
                    ),
                  _MetaItem(
                    icon: Icons.event_outlined,
                    text: 'Hạn: ${formatTaskDateTime(task.dueDate)}',
                    color: task.isOverdue ? const Color(0xFFB91C1C) : null,
                  ),
                  if (task.handledByName != null)
                    _MetaItem(
                      icon: Icons.person_outline_rounded,
                      text: task.handledByName!,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Tiến độ',
                    style: AppTheme.label12.copyWith(
                      color: context.secondaryTextColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progressValue,
                        minHeight: 7,
                        backgroundColor: context.isDarkMode
                            ? Colors.white.withValues(alpha: 0.1)
                            : const Color(0xFFE5EAE7),
                        valueColor:
                            AlwaysStoppedAnimation<Color>(progressColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${task.progressPercent}%',
                    style: AppTheme.title12.copyWith(
                      color: progressColor,
                    ),
                  ),
                ],
              ),
              if (task.needsAcknowledge) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TextButton(
                        onPressed: onTap,
                        child: const Text('Xem chi tiết'),
                      ),
                      FilledButton.icon(
                        key: ValueKey('quick-ack-${task.id}'),
                        onPressed: isAcknowledging ? null : onAcknowledge,
                        style: FilledButton.styleFrom(
                          backgroundColor: CitizenPalette.primaryEmerald,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        icon: isAcknowledging
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_circle_outline, size: 17),
                        label: const Text('Tiếp nhận'),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskThumbnail extends StatelessWidget {
  const _TaskThumbnail({
    required this.url,
    required this.isUrgent,
  });

  final String? url;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: isUrgent
            ? const Color(0xFFFEE2E2)
            : CitizenPalette.resolvedBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        isUrgent ? Icons.warning_amber_rounded : Icons.engineering_outlined,
        color: isUrgent
            ? const Color(0xFFDC2626)
            : CitizenPalette.primaryEmerald,
        size: 28,
      ),
    );

    if (url == null || url!.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 64,
        height: 64,
        child: Image.network(
          url!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback,
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.text,
    this.color,
  });

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.secondaryTextColor;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: fg),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body12.copyWith(color: fg),
          ),
        ),
      ],
    );
  }
}

class _EmptyTasksState extends StatelessWidget {
  const _EmptyTasksState({
    required this.hasFilters,
    required this.onResetFilters,
  });

  final bool hasFilters;
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.task_alt_rounded,
              size: 56,
              color: CitizenPalette.primaryEmerald.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 12),
            Text(
              hasFilters
                  ? 'Không tìm thấy nhiệm vụ phù hợp'
                  : 'Chưa có nhiệm vụ nào được giao',
              style: AppTheme.title16.copyWith(color: context.primaryTextColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasFilters
                  ? 'Thử thay đổi bộ lọc trạng thái hoặc từ khóa tìm kiếm.'
                  : 'Các phản ánh được điều phối cho đơn vị sẽ hiển thị tại đây.',
              style: AppTheme.body14.copyWith(
                color: context.secondaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
            if (hasFilters) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onResetFilters,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: const Text('Xóa bộ lọc'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 52,
              color: AppColors.rambutan100,
            ),
            const SizedBox(height: 12),
            Text(
              'Không thể tải danh sách công việc',
              style: AppTheme.title16.copyWith(color: context.primaryTextColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: AppTheme.body12.copyWith(
                color: context.secondaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: CitizenPalette.primaryEmerald,
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
