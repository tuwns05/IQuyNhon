import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../model/dispatcher_models.dart';
import '../../repository/dispatcher_repository.dart';

final dispatcherDashboardProvider =
    FutureProvider.autoDispose<DispatcherDashboardData>((ref) {
  return ref.watch(dispatcherRepositoryProvider).fetchDashboard();
});

final moderationSearchProvider =
    NotifierProvider<ModerationSearchNotifier, String>(
  ModerationSearchNotifier.new,
);

class ModerationSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String query) => state = query;
}

final pendingReportsProvider =
    FutureProvider.autoDispose<List<DispatcherReportItem>>((ref) {
  final search = ref.watch(moderationSearchProvider);
  return ref
      .watch(dispatcherRepositoryProvider)
      .fetchReports(status: 'PENDING', search: search);
});

final verificationReportsProvider =
    FutureProvider.autoDispose<List<DispatcherReportItem>>((ref) {
  final search = ref.watch(moderationSearchProvider);
  return ref
      .watch(dispatcherRepositoryProvider)
      .fetchReports(status: 'PENDING_VERIFICATION', search: search);
});

final dispatcherAgenciesProvider =
    FutureProvider.autoDispose<List<AgencyItem>>((ref) {
  return ref.watch(dispatcherRepositoryProvider).fetchAgencies();
});

final dispatcherCategoriesProvider =
    FutureProvider.autoDispose<List<CategoryItem>>((ref) {
  return ref.watch(dispatcherRepositoryProvider).fetchCategories();
});

final staffRoleFilterProvider =
    NotifierProvider<StaffRoleFilterNotifier, String?>(
  StaffRoleFilterNotifier.new,
);

class StaffRoleFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? role) => state = role;
}

final dispatcherUsersProvider =
    FutureProvider.autoDispose<List<StaffUserItem>>((ref) {
  final roleFilter = ref.watch(staffRoleFilterProvider);
  return ref.watch(dispatcherRepositoryProvider).fetchUsers(role: roleFilter);
});
