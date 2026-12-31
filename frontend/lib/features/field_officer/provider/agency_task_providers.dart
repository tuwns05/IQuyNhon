import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/agency_task_models.dart';
import '../repository/agency_task_repository.dart';

final agencyTaskStatusFilterProvider =
    NotifierProvider<AgencyTaskStatusFilterNotifier, String?>(
  AgencyTaskStatusFilterNotifier.new,
);

class AgencyTaskStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? status) => state = status;
}

final agencyTaskPriorityFilterProvider =
    NotifierProvider<AgencyTaskPriorityFilterNotifier, String?>(
  AgencyTaskPriorityFilterNotifier.new,
);

class AgencyTaskPriorityFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? priority) => state = priority;
}

final agencyTaskSearchProvider =
    NotifierProvider<AgencyTaskSearchNotifier, String>(
  AgencyTaskSearchNotifier.new,
);

class AgencyTaskSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String query) => state = query;
}

final selectedTaskIdProvider =
    NotifierProvider<SelectedTaskIdNotifier, int?>(
  SelectedTaskIdNotifier.new,
);

class SelectedTaskIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? id) => state = id;

  void clear() => state = null;
}

final selectedTaskSnapshotProvider =
    NotifierProvider<SelectedTaskSnapshotNotifier, AgencyTaskItem?>(
  SelectedTaskSnapshotNotifier.new,
);

class SelectedTaskSnapshotNotifier extends Notifier<AgencyTaskItem?> {
  @override
  AgencyTaskItem? build() => null;

  void setTask(AgencyTaskItem? task) => state = task;

  void clear() => state = null;
}

final agencyTasksProvider =
    FutureProvider.autoDispose<AgencyTasksPage>((ref) {
  final status = ref.watch(agencyTaskStatusFilterProvider);
  final priority = ref.watch(agencyTaskPriorityFilterProvider);
  final search = ref.watch(agencyTaskSearchProvider);
  return ref.watch(agencyTaskRepositoryProvider).fetchTasks(
        status: status,
        priority: priority,
        search: search,
      );
});
