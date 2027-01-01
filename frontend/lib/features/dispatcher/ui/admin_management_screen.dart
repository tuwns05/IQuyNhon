import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/app_strings.dart';
import '../../../constants/domain_enums.dart';
import '../../../theme/app_theme.dart';
import '../model/dispatcher_models.dart';
import '../repository/dispatcher_repository.dart';
import 'view_model/dispatcher_providers.dart';
import 'widgets/agency_performance_card.dart';
import 'widgets/dispatcher_theme.dart';
import 'widgets/news_management_tab.dart';

class AdminManagementScreen extends ConsumerStatefulWidget {
  const AdminManagementScreen({super.key});

  @override
  ConsumerState<AdminManagementScreen> createState() =>
      _AdminManagementScreenState();
}

class _AdminManagementScreenState extends ConsumerState<AdminManagementScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return Scaffold(
      backgroundColor: DispatcherPalette.canvas(context),
      appBar: isWide
          ? null
          : AppBar(
              backgroundColor: DispatcherPalette.surface(context),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              title: Text(
                AppStrings.adminManagementTitle,
                style: AppTheme.title18.copyWith(
                  color: DispatcherPalette.textPrimary(context),
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(
                  height: 1,
                  color: DispatcherPalette.border(context),
                ),
              ),
            ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isWide ? 24 : 16,
                  18,
                  isWide ? 24 : 16,
                  12,
                ),
                child: isWide
                    ? Row(
                        children: [
                          DispatcherSegmentedTabs(
                            labels: const [
                              AppStrings.tabCategories,
                              AppStrings.tabAgencies,
                              AppStrings.tabStaffAccounts,
                              'Tin tức',
                            ],
                            selectedIndex: _selectedTab,
                            onChanged: (i) => setState(() => _selectedTab = i),
                          ),
                          const Spacer(),
                          if (_selectedTab == 0)
                            FilledButton.icon(
                              onPressed: () =>
                                  _showCategoryDialog(context, ref),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text(AppStrings.addCategory),
                            ),
                          if (_selectedTab == 2)
                            FilledButton.icon(
                              onPressed: () =>
                                  _showCreateStaffDialog(context, ref),
                              icon: const Icon(
                                Icons.person_add_alt_1_rounded,
                                size: 18,
                              ),
                              label: const Text(AppStrings.addStaffAccount),
                            ),
                          if (_selectedTab == 3)
                            FilledButton.icon(
                              onPressed: () =>
                                  showNewsFormDialog(context, ref),
                              icon: const Icon(
                                Icons.post_add_rounded,
                                size: 18,
                              ),
                              label: const Text('Đăng tin tức'),
                            ),
                        ],
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DispatcherSegmentedTabs(
                          labels: const [
                            AppStrings.tabCategories,
                            AppStrings.tabAgencies,
                            AppStrings.tabStaffAccounts,
                            'Tin tức',
                          ],
                          selectedIndex: _selectedTab,
                          onChanged: (i) => setState(() => _selectedTab = i),
                        ),
                      ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _selectedTab,
                  children: const [
                    _CategoriesTab(),
                    _AgenciesTab(),
                    _StaffAccountsTab(),
                    DispatcherNewsManagementTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: isWide
          ? null
          : _selectedTab == 0
              ? FloatingActionButton.extended(
                  heroTag: 'add_category_fab',
                  backgroundColor: DispatcherPalette.primaryBlue,
                  foregroundColor: Colors.white,
                  onPressed: () => _showCategoryDialog(context, ref),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(AppStrings.addCategory),
                )
              : _selectedTab == 2
                  ? FloatingActionButton.extended(
                      heroTag: 'add_staff_fab',
                      backgroundColor: DispatcherPalette.primaryBlue,
                      foregroundColor: Colors.white,
                      onPressed: () => _showCreateStaffDialog(context, ref),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text(AppStrings.addStaffAccount),
                    )
                  : _selectedTab == 3
                      ? FloatingActionButton.extended(
                          heroTag: 'add_news_fab',
                          backgroundColor: DispatcherPalette.primaryBlue,
                          foregroundColor: Colors.white,
                          onPressed: () => showNewsFormDialog(context, ref),
                          icon: const Icon(Icons.post_add_rounded),
                          label: const Text('Đăng tin tức'),
                        )
                      : null,
    );
  }
}

class _CategoriesTab extends ConsumerWidget {
  const _CategoriesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(dispatcherCategoriesProvider);

    return RefreshIndicator(
      color: DispatcherPalette.primaryBlue,
      onRefresh: () async {
        ref.invalidate(dispatcherCategoriesProvider);
        await ref.read(dispatcherCategoriesProvider.future);
      },
      child: categoriesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: DispatcherPalette.primaryBlue,
          ),
        ),
        error: (err, _) => DispatcherErrorView(
          message: err.toString(),
          onRetry: () => ref.invalidate(dispatcherCategoriesProvider),
          retryLabel: AppStrings.retry,
        ),
        data: (categories) {
          if (categories.isEmpty) {
            return const DispatcherEmptyView(
              icon: Icons.category_outlined,
              title: AppStrings.emptyCategories,
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final useTable = constraints.maxWidth >= 820;
              if (useTable) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
                  children: [
                    DispatcherCard(
                      padding: EdgeInsets.zero,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: constraints.maxWidth - 48,
                            ),
                            child: DataTable(
                              dataRowMinHeight: 56,
                              dataRowMaxHeight: 62,
                              headingRowHeight: 46,
                              columns: const [
                                DataColumn(label: Text('ID')),
                                DataColumn(label: Text('TÊN DANH MỤC SỰ CỐ')),
                                DataColumn(
                                    label: Text('ĐƠN VỊ PHỤ TRÁCH MẶC ĐỊNH')),
                                DataColumn(label: Text('THAO TÁC')),
                              ],
                              rows: categories.map((cat) {
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        '#${cat.id}',
                                        style: AppTheme.body14.copyWith(
                                          color: DispatcherPalette
                                              .textSecondary(context),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: DispatcherPalette
                                                  .blueTint(context),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Icon(
                                              Icons.category_outlined,
                                              size: 16,
                                              color: DispatcherPalette
                                                  .primaryBlue,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            cat.name,
                                            style: AppTheme.title14.copyWith(
                                              color:
                                                  DispatcherPalette.textPrimary(
                                                      context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      cat.defaultAgencyName != null
                                          ? DispatcherStatusBadge(
                                              label: cat.defaultAgencyName!,
                                              color:
                                                  DispatcherPalette.primaryBlue,
                                              icon: Icons.apartment_rounded,
                                            )
                                          : Text(
                                              AppStrings.noDefaultAgency,
                                              style: AppTheme.body12.copyWith(
                                                color: DispatcherPalette
                                                    .textSecondary(context),
                                              ),
                                            ),
                                    ),
                                    DataCell(
                                      OutlinedButton.icon(
                                        onPressed: () => _showCategoryDialog(
                                          context,
                                          ref,
                                          existing: cat,
                                        ),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Sửa'),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  return DispatcherCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: DispatcherPalette.blueTint(context),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.category_outlined,
                          color: DispatcherPalette.primaryBlue,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        cat.name,
                        style: AppTheme.title14.copyWith(
                          color: DispatcherPalette.textPrimary(context),
                        ),
                      ),
                      subtitle: Text(
                        cat.defaultAgencyName ?? AppStrings.noDefaultAgency,
                        style: AppTheme.body12.copyWith(
                          color: DispatcherPalette.textSecondary(context),
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            _showCategoryDialog(context, ref, existing: cat),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _AgenciesTab extends ConsumerWidget {
  const _AgenciesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agenciesAsync = ref.watch(dispatcherAgenciesProvider);

    return RefreshIndicator(
      color: DispatcherPalette.primaryBlue,
      onRefresh: () async {
        ref.invalidate(dispatcherAgenciesProvider);
        await ref.read(dispatcherAgenciesProvider.future);
      },
      child: agenciesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: DispatcherPalette.primaryBlue,
          ),
        ),
        error: (err, _) => DispatcherErrorView(
          message: err.toString(),
          onRetry: () => ref.invalidate(dispatcherAgenciesProvider),
          retryLabel: AppStrings.retry,
        ),
        data: (agencies) {
          if (agencies.isEmpty) {
            return const DispatcherEmptyView(
              icon: Icons.apartment_rounded,
              title: AppStrings.emptyAgencies,
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final useTable = constraints.maxWidth >= 820;
              if (useTable) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
                  children: [
                    DispatcherCard(
                      padding: EdgeInsets.zero,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: constraints.maxWidth - 48,
                            ),
                            child: DataTable(
                              dataRowMinHeight: 60,
                              dataRowMaxHeight: 66,
                              headingRowHeight: 46,
                              columns: const [
                                DataColumn(label: Text('ĐƠN VỊ')),
                                DataColumn(label: Text('MÃ')),
                                DataColumn(label: Text('HOTLINE')),
                                DataColumn(label: Text('TRẠNG THÁI')),
                                DataColumn(label: Text('THAO TÁC')),
                              ],
                              rows: agencies.map((agency) {
                                final accent = agencyAccentColor(agency.code);
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 34,
                                            height: 34,
                                            decoration: BoxDecoration(
                                              color: DispatcherPalette.tint(
                                                  context, accent),
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                            ),
                                            child: Icon(
                                              agencyIcon(agency.code),
                                              size: 18,
                                              color: accent,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            agency.name,
                                            style: AppTheme.title14.copyWith(
                                              color:
                                                  DispatcherPalette.textPrimary(
                                                      context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      DispatcherStatusBadge(
                                        label: agency.code,
                                        color: accent,
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        agency.hotline ?? 'Chưa cập nhật',
                                        style: AppTheme.body14.copyWith(
                                          color: DispatcherPalette
                                              .textSecondary(context),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Switch(
                                            value: agency.isActive,
                                            onChanged: (val) => _toggleAgency(
                                              context,
                                              ref,
                                              agency,
                                              val,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          DispatcherStatusBadge(
                                            label: agency.isActive
                                                ? AppStrings.agencyActiveLabel
                                                : AppStrings
                                                    .agencyInactiveLabel,
                                            color: agency.isActive
                                                ? DispatcherPalette.success
                                                : DispatcherPalette
                                                    .textSecondary(context),
                                            showDot: true,
                                          ),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      OutlinedButton.icon(
                                        onPressed: () => _showEditAgencyDialog(
                                          context,
                                          ref,
                                          agency,
                                        ),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Cập nhật'),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: agencies.length,
                itemBuilder: (context, index) {
                  final agency = agencies[index];
                  final accent = agencyAccentColor(agency.code);
                  return DispatcherCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: DispatcherPalette.tint(context, accent),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            agencyIcon(agency.code),
                            color: accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                agency.name,
                                style: AppTheme.title14.copyWith(
                                  color: DispatcherPalette.textPrimary(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${agency.code} · Hotline: ${agency.hotline ?? "Chưa cập nhật"}',
                                style: AppTheme.body12.copyWith(
                                  color:
                                      DispatcherPalette.textSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: agency.isActive,
                          onChanged: (val) =>
                              _toggleAgency(context, ref, agency, val),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _showEditAgencyDialog(context, ref, agency),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _toggleAgency(
    BuildContext context,
    WidgetRef ref,
    AgencyItem agency,
    bool val,
  ) async {
    try {
      await ref
          .read(dispatcherRepositoryProvider)
          .updateAgency(id: agency.id, isActive: val);
      ref.invalidate(dispatcherAgenciesProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }
}

class _StaffAccountsTab extends ConsumerWidget {
  const _StaffAccountsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(dispatcherUsersProvider);
    final roleFilter = ref.watch(staffRoleFilterProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.fromLTRB(isWide ? 24 : 16, 0, 16, 12),
          child: Row(
            children: [
              _RoleFilterPill(
                label: AppStrings.filterAll,
                selected: roleFilter == null,
                onTap: () =>
                    ref.read(staffRoleFilterProvider.notifier).select(null),
              ),
              const SizedBox(width: 8),
              _RoleFilterPill(
                label: AppStrings.staffRoleAgency,
                selected: roleFilter == 'agency',
                onTap: () =>
                    ref.read(staffRoleFilterProvider.notifier).select('agency'),
              ),
              const SizedBox(width: 8),
              _RoleFilterPill(
                label: AppStrings.staffRoleDispatcher,
                selected: roleFilter == 'dispatcher',
                onTap: () => ref
                    .read(staffRoleFilterProvider.notifier)
                    .select('dispatcher'),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: DispatcherPalette.primaryBlue,
            onRefresh: () async {
              ref.invalidate(dispatcherUsersProvider);
              await ref.read(dispatcherUsersProvider.future);
            },
            child: usersAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: DispatcherPalette.primaryBlue,
                ),
              ),
              error: (err, _) => DispatcherErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(dispatcherUsersProvider),
                retryLabel: AppStrings.retry,
              ),
              data: (users) {
                if (users.isEmpty) {
                  return const DispatcherEmptyView(
                    icon: Icons.people_outline_rounded,
                    title: AppStrings.emptyUsers,
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final useTable = constraints.maxWidth >= 860;
                    if (useTable) {
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                        children: [
                          DispatcherCard(
                            padding: EdgeInsets.zero,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minWidth: constraints.maxWidth - 48,
                                  ),
                                  child: DataTable(
                                    dataRowMinHeight: 60,
                                    dataRowMaxHeight: 66,
                                    headingRowHeight: 46,
                                    columns: const [
                                      DataColumn(label: Text('HỌ VÀ TÊN')),
                                      DataColumn(label: Text('LIÊN HỆ')),
                                      DataColumn(label: Text('VAI TRÒ')),
                                      DataColumn(label: Text('ĐƠN VỊ / ĐỊA BÀN')),
                                      DataColumn(label: Text('TRẠNG THÁI')),
                                    ],
                                    rows: users.map((user) {
                                      final roleColor =
                                          user.role == 'dispatcher'
                                              ? DispatcherPalette.indigo
                                              : DispatcherPalette.primaryBlue;
                                      return DataRow(
                                        cells: [
                                          DataCell(
                                            Text(
                                              user.fullName,
                                              style: AppTheme.title14.copyWith(
                                                color: DispatcherPalette
                                                    .textPrimary(context),
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              [
                                                if (user.phone != null)
                                                  user.phone!,
                                                if (user.email != null)
                                                  user.email!,
                                              ].join(' · '),
                                              style: AppTheme.body12.copyWith(
                                                color: DispatcherPalette
                                                    .textSecondary(context),
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            DispatcherStatusBadge(
                                              label: user.roleLabel,
                                              color: roleColor,
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              [
                                                if (user.agencyName != null)
                                                  user.agencyName!,
                                                if (user.managedWard != null)
                                                  user.managedWard!,
                                              ].join(' · ').ifEmpty('—'),
                                              style: AppTheme.body12.copyWith(
                                                color: DispatcherPalette
                                                    .textPrimary(context),
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Switch(
                                                  value: user.isActive,
                                                  onChanged: (val) =>
                                                      _toggleUser(
                                                    context,
                                                    ref,
                                                    user,
                                                    val,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                DispatcherStatusBadge(
                                                  label: user.isActive
                                                      ? AppStrings.accountActive
                                                      : AppStrings
                                                          .accountLocked,
                                                  color: user.isActive
                                                      ? DispatcherPalette
                                                          .success
                                                      : DispatcherPalette
                                                          .danger,
                                                  showDot: true,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final roleColor = user.role == 'dispatcher'
                            ? DispatcherPalette.indigo
                            : DispatcherPalette.primaryBlue;
                        return DispatcherCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: DispatcherPalette.tint(
                                      context, roleColor),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  user.role == 'dispatcher'
                                      ? Icons.admin_panel_settings_outlined
                                      : Icons.badge_outlined,
                                  color: roleColor,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.fullName,
                                      style: AppTheme.title14.copyWith(
                                        color: DispatcherPalette.textPrimary(
                                            context),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      [
                                        if (user.phone != null) user.phone!,
                                        if (user.email != null) user.email!,
                                      ].join(' · '),
                                      style: AppTheme.body12.copyWith(
                                        color: DispatcherPalette.textSecondary(
                                            context),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    DispatcherStatusBadge(
                                      label: [
                                        user.roleLabel,
                                        if (user.agencyName != null)
                                          user.agencyName!,
                                      ].join(' · '),
                                      color: roleColor,
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: user.isActive,
                                onChanged: (val) =>
                                    _toggleUser(context, ref, user, val),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _toggleUser(
    BuildContext context,
    WidgetRef ref,
    StaffUserItem user,
    bool val,
  ) async {
    try {
      await ref
          .read(dispatcherRepositoryProvider)
          .updateUserActive(id: user.id, isActive: val);
      ref.invalidate(dispatcherUsersProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }
}

class _RoleFilterPill extends StatelessWidget {
  const _RoleFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? DispatcherPalette.primaryBlue
                : DispatcherPalette.surface(context),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? DispatcherPalette.primaryBlue
                  : DispatcherPalette.border(context),
            ),
          ),
          child: Text(
            label,
            style: AppTheme.title12.copyWith(
              color: selected
                  ? Colors.white
                  : DispatcherPalette.textSecondary(context),
            ),
          ),
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

Future<void> _showCategoryDialog(
  BuildContext context,
  WidgetRef ref, {
  CategoryItem? existing,
}) async {
  final agencies = await ref.read(dispatcherAgenciesProvider.future);
  if (!context.mounted) return;

  final nameController = TextEditingController(text: existing?.name ?? '');
  int? selectedAgencyId = existing?.defaultAgencyId;
  bool saving = false;
  String? error;

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(
          existing == null ? AppStrings.addCategory : AppStrings.editCategory,
          style: AppTheme.title18,
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: AppStrings.categoryNameLabel,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: selectedAgencyId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: AppStrings.defaultAgencyLabel,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text(AppStrings.noDefaultAgency),
                    ),
                    ...agencies.map(
                      (a) => DropdownMenuItem<int?>(
                        value: a.id,
                        child: Text(a.name),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => selectedAgencyId = val),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    style:
                        AppTheme.body12.copyWith(color: DispatcherPalette.danger),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: saving ? null : () => Navigator.of(dialogCtx).pop(),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (nameController.text.trim().length < 2) {
                      setState(() => error = AppStrings.validatorRequiredField);
                      return;
                    }
                    setState(() {
                      saving = true;
                      error = null;
                    });
                    try {
                      final repo = ref.read(dispatcherRepositoryProvider);
                      if (existing == null) {
                        await repo.createCategory(
                          name: nameController.text,
                          defaultAgencyId: selectedAgencyId,
                        );
                      } else {
                        await repo.updateCategory(
                          id: existing.id,
                          name: nameController.text,
                          defaultAgencyId: selectedAgencyId,
                        );
                      }
                      ref.invalidate(dispatcherCategoriesProvider);
                      if (dialogCtx.mounted) {
                        Navigator.of(dialogCtx).pop();
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              existing == null
                                  ? AppStrings.createCategorySuccess
                                  : AppStrings.updateSuccess,
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      setState(() {
                        saving = false;
                        error = e.toString();
                      });
                    }
                  },
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    ),
  );
  nameController.dispose();
}

Future<void> _showEditAgencyDialog(
  BuildContext context,
  WidgetRef ref,
  AgencyItem agency,
) async {
  final nameController = TextEditingController(text: agency.name);
  final hotlineController = TextEditingController(text: agency.hotline ?? '');
  bool saving = false;
  String? error;

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(
          '${AppStrings.editAgency} (${agency.code})',
          style: AppTheme.title18,
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: AppStrings.agencyNameLabel,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hotlineController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: AppStrings.agencyHotlineLabel,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    style:
                        AppTheme.body12.copyWith(color: DispatcherPalette.danger),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: saving ? null : () => Navigator.of(dialogCtx).pop(),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (nameController.text.trim().length < 2) {
                      setState(() => error = AppStrings.validatorRequiredField);
                      return;
                    }
                    setState(() {
                      saving = true;
                      error = null;
                    });
                    try {
                      await ref.read(dispatcherRepositoryProvider).updateAgency(
                            id: agency.id,
                            name: nameController.text,
                            hotline: hotlineController.text,
                          );
                      ref.invalidate(dispatcherAgenciesProvider);
                      if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(AppStrings.updateSuccess),
                          ),
                        );
                      }
                    } catch (e) {
                      setState(() {
                        saving = false;
                        error = e.toString();
                      });
                    }
                  },
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    ),
  );
  nameController.dispose();
  hotlineController.dispose();
}

Future<void> _showCreateStaffDialog(BuildContext context, WidgetRef ref) async {
  final agencies = await ref.read(dispatcherAgenciesProvider.future);
  if (!context.mounted) return;

  final fullNameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  String role = 'agency';
  int? agencyId = agencies.isNotEmpty ? agencies.first.id : null;
  String? managedWard = kQuyNhonWards.first;
  bool saving = false;
  String? error;

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(AppStrings.addStaffAccount, style: AppTheme.title18),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: fullNameController,
                  decoration: const InputDecoration(
                    labelText: AppStrings.fullNameLabel,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: AppStrings.phoneOptionalLabel,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: AppStrings.emailOptionalLabel,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: AppStrings.passwordLabel,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: AppStrings.staffRoleLabel,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'agency',
                      child: Text(AppStrings.staffRoleAgency),
                    ),
                    DropdownMenuItem(
                      value: 'dispatcher',
                      child: Text(AppStrings.staffRoleDispatcher),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => role = val);
                  },
                ),
                if (role == 'agency') ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: agencyId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: AppStrings.agencyLabel,
                    ),
                    items: agencies
                        .map(
                          (a) => DropdownMenuItem<int>(
                            value: a.id,
                            child: Text(a.name),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => agencyId = val),
                  ),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: managedWard,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: AppStrings.managedWardLabel,
                  ),
                  items: kQuyNhonWards
                      .map(
                        (w) => DropdownMenuItem<String>(
                          value: w,
                          child: Text(w),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => managedWard = val),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    style:
                        AppTheme.body12.copyWith(color: DispatcherPalette.danger),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: saving ? null : () => Navigator.of(dialogCtx).pop(),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (fullNameController.text.trim().length < 2) {
                      setState(() => error = AppStrings.validatorRequiredField);
                      return;
                    }
                    if (phoneController.text.trim().isEmpty &&
                        emailController.text.trim().isEmpty) {
                      setState(
                        () => error = AppStrings.validatorRequirePhoneOrEmail,
                      );
                      return;
                    }
                    if (passwordController.text.length < 8) {
                      setState(
                        () => error = AppStrings.validatorPasswordMinLength,
                      );
                      return;
                    }
                    if (role == 'agency' && agencyId == null) {
                      setState(() => error = AppStrings.validatorRequiredField);
                      return;
                    }

                    setState(() {
                      saving = true;
                      error = null;
                    });
                    try {
                      await ref
                          .read(dispatcherRepositoryProvider)
                          .createStaffAccount(
                            fullName: fullNameController.text,
                            phone: phoneController.text,
                            email: emailController.text,
                            password: passwordController.text,
                            role: role,
                            agencyId: role == 'agency' ? agencyId : null,
                            managedWard: managedWard,
                          );
                      ref.invalidate(dispatcherUsersProvider);
                      if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(AppStrings.createStaffSuccess),
                          ),
                        );
                      }
                    } catch (e) {
                      setState(() {
                        saving = false;
                        error = e.toString();
                      });
                    }
                  },
            child: const Text(AppStrings.confirm),
          ),
        ],
      ),
    ),
  );

  fullNameController.dispose();
  phoneController.dispose();
  emailController.dispose();
  passwordController.dispose();
}
