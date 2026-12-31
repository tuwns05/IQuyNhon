import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_mvvm_riverpod/constants/domain_enums.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/model/auth_user.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/state/authentication_state.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/view_model/authentication_view_model.dart';
import 'package:flutter_mvvm_riverpod/features/field_officer/model/agency_task_models.dart';
import 'package:flutter_mvvm_riverpod/features/field_officer/repository/agency_task_repository.dart';
import 'package:flutter_mvvm_riverpod/features/field_officer/ui/assigned_tasks_screen.dart';
import 'package:flutter_mvvm_riverpod/features/field_officer/ui/field_officer_shell_screen.dart';
import 'package:flutter_mvvm_riverpod/features/field_officer/ui/field_operation_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthViewModel extends AuthViewModel {
  @override
  FutureOr<AuthenticationState> build() async => const AuthenticationState(
        status: AuthStatus.authenticated,
        user: AuthUser(
          id: '10',
          fullName: 'Cán bộ hiện trường mẫu',
          email: 'officer@iquynhon.vn',
          role: UserRole.agency,
        ),
      );
}

class _FakeAgencyTaskRepository implements AgencyTaskRepository {
  _FakeAgencyTaskRepository({List<AgencyTaskItem>? initialTasks})
      : tasks = List<AgencyTaskItem>.from(initialTasks ?? _seedTasks());

  final List<AgencyTaskItem> tasks;
  final List<int> acknowledgedIds = <int>[];
  final List<({int taskId, int progressPercent, String? note})> progressCalls =
      [];
  final List<({int taskId, String reason})> returnCalls = [];
  final List<String?> lastStatusQueries = <String?>[];
  final List<String?> lastSearchQueries = <String?>[];

  static List<AgencyTaskItem> _seedTasks() {
    final now = DateTime.now();
    return [
      AgencyTaskItem(
        id: 101,
        title: 'Hố ga mất nắp đường Nguyễn Tất Thành',
        description: 'Hố ga không nắp gây nguy hiểm cho người tham gia giao thông.',
        lat: 13.7792,
        lng: 109.2332,
        address: '124 Nguyễn Tất Thành',
        wardName: 'Quy Nhơn',
        status: 'IN_PROGRESS',
        priority: 'HIGH',
        progressPercent: 0,
        reportType: 'URGENT',
        categoryId: 1,
        categoryName: 'Hạ tầng giao thông',
        citizenName: 'Nguyễn Văn A',
        citizenPhone: '0905123456',
        assignedAgencyId: 2,
        assignedAgencyCode: 'TRAFFIC',
        assignedAgencyName: 'Giao thông và hạ tầng đường bộ',
        handledByUserId: null,
        handledByName: null,
        dueDate: now.subtract(const Duration(hours: 3)),
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      AgencyTaskItem(
        id: 102,
        title: 'Đèn đường hỏng tại Xuân Diệu',
        description: 'Hai trụ đèn không sáng liên tiếp 3 đêm.',
        lat: 13.7805,
        lng: 109.2325,
        address: '80 Xuân Diệu',
        wardName: 'Quy Nhơn',
        status: 'IN_PROGRESS',
        priority: 'MEDIUM',
        progressPercent: 40,
        categoryId: 3,
        categoryName: 'Chiếu sáng công cộng',
        assignedAgencyId: 3,
        assignedAgencyCode: 'LIGHTING',
        assignedAgencyName: 'Chiếu sáng công cộng',
        handledByUserId: 10,
        handledByName: 'Cán bộ hiện trường mẫu',
        dueDate: now.add(const Duration(days: 2)),
        createdAt: now.subtract(const Duration(hours: 10)),
      ),
      AgencyTaskItem(
        id: 103,
        title: 'Rác thải ùn ứ hẻm 45 Lê Hồng Phong',
        description: 'Cần thu gom sạch khu vực tập kết rác.',
        lat: 13.7535,
        lng: 109.2142,
        address: '45 Lê Hồng Phong',
        wardName: 'Quy Nhơn Nam',
        status: 'PENDING_VERIFICATION',
        priority: 'LOW',
        progressPercent: 100,
        categoryId: 2,
        categoryName: 'Môi trường đô thị',
        assignedAgencyId: 1,
        assignedAgencyCode: 'ENV',
        assignedAgencyName: 'Môi trường đô thị',
        handledByUserId: 10,
        handledByName: 'Cán bộ hiện trường mẫu',
        dueDate: now.add(const Duration(days: 1)),
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ];
  }

  @override
  Future<AgencyTasksPage> fetchTasks({
    String? status,
    String? priority,
    String? search,
    int page = 1,
    int limit = 50,
  }) async {
    lastStatusQueries.add(status);
    lastSearchQueries.add(search);

    final q = (search ?? '').trim().toLowerCase();
    final filtered = tasks.where((t) {
      if (status != null && status.isNotEmpty && t.status != status) {
        return false;
      }
      if (priority != null && priority.isNotEmpty && t.priority != priority) {
        return false;
      }
      if (q.isNotEmpty &&
          !t.title.toLowerCase().contains(q) &&
          !t.address.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    final summary = AgencyTasksSummary(
      total: tasks.length,
      unacknowledged: tasks.where((t) => t.needsAcknowledge).length,
      inProgress: tasks.where((t) => t.status == 'IN_PROGRESS').length,
      pendingVerification:
          tasks.where((t) => t.status == 'PENDING_VERIFICATION').length,
      overdue: tasks.where((t) => t.isOverdue).length,
    );

    return AgencyTasksPage(
      items: filtered,
      meta: AgencyTasksMeta(
        page: page,
        limit: limit,
        total: filtered.length,
        totalPages: 1,
      ),
      summary: summary,
    );
  }

  @override
  Future<AgencyTaskItem> acknowledgeTask(int taskId) async {
    acknowledgedIds.add(taskId);
    final idx = tasks.indexWhere((t) => t.id == taskId);
    final updated = tasks[idx].copyWith(
      handledByUserId: 10,
      handledByName: 'Cán bộ hiện trường mẫu',
      startedAt: DateTime.now(),
    );
    tasks[idx] = updated;
    return updated;
  }

  @override
  Future<AgencyTaskItem> updateProgress({
    required int taskId,
    required int progressPercent,
    String? note,
  }) async {
    progressCalls.add((
      taskId: taskId,
      progressPercent: progressPercent,
      note: note,
    ));
    final idx = tasks.indexWhere((t) => t.id == taskId);
    final updated = tasks[idx].copyWith(progressPercent: progressPercent);
    tasks[idx] = updated;
    return updated;
  }

  @override
  Future<AgencyTaskItem> submitResolution({
    required int taskId,
    required List<String> afterImages,
    String? note,
  }) async {
    final idx = tasks.indexWhere((t) => t.id == taskId);
    final updated = tasks[idx].copyWith(
      status: 'PENDING_VERIFICATION',
      progressPercent: 100,
      afterImages: afterImages,
      resolvedAt: DateTime.now(),
    );
    tasks[idx] = updated;
    return updated;
  }

  @override
  Future<ReturnTaskResult> returnTask({
    required int taskId,
    required String reason,
  }) async {
    returnCalls.add((taskId: taskId, reason: reason));
    tasks.removeWhere((t) => t.id == taskId);
    return ReturnTaskResult(id: taskId, status: 'PENDING', returned: true);
  }

  @override
  Future<UploadedResolutionMedia> uploadResolutionImage({
    required Uint8List bytes,
    required String filename,
    String? mimeType,
  }) async {
    return UploadedResolutionMedia(
      url: 'https://cdn.iquynhon.vn/after/$filename',
      mediaType: 'image',
      mimeType: mimeType ?? 'image/jpeg',
      size: bytes.length,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('AssignedTasksScreen renders KPI summary, filters and quick ack',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final fakeRepo = _FakeAgencyTaskRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyTaskRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(
          home: AssignedTasksScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // KPI cards visible with expected labels & counts
    expect(find.byKey(const ValueKey('kpi-unacknowledged')), findsOneWidget);
    expect(find.byKey(const ValueKey('kpi-in-progress')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('kpi-pending-verification')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('kpi-overdue')), findsOneWidget);

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('kpi-in-progress')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('kpi-overdue')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    // Quick acknowledge button only shown for unacknowledged IN_PROGRESS task #101
    expect(find.byKey(const ValueKey('quick-ack-101')), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-ack-102')), findsNothing);
    expect(find.byKey(const ValueKey('quick-ack-103')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('quick-ack-101')));
    await tester.pumpAndSettle();
    expect(fakeRepo.acknowledgedIds, [101]);
    expect(find.byKey(const ValueKey('quick-ack-101')), findsNothing);

    // Filter chip: Chờ nghiệm thu (scroll horizontal chip list first on narrow mobile)
    final pendingChip =
        find.byKey(const ValueKey('task-filter-PENDING_VERIFICATION'));
    final chipList = find.byType(ListView).first;
    await tester.drag(chipList, const Offset(-260, 0));
    await tester.pumpAndSettle();
    await tester.ensureVisible(pendingChip);
    await tester.tap(pendingChip);
    await tester.pumpAndSettle();

    expect(fakeRepo.lastStatusQueries.last, 'PENDING_VERIFICATION');
    expect(find.byKey(const ValueKey('task-card-103')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-card-101')), findsNothing);

    // Search filtering
    await tester.enterText(
      find.byKey(const ValueKey('tasks-search-field')),
      'Lê Hồng Phong',
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(fakeRepo.lastSearchQueries.last, 'Lê Hồng Phong');
    expect(find.byKey(const ValueKey('task-card-103')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'FieldOfficerShellScreen uses NavigationRail on web and opens selected task',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final fakeRepo = _FakeAgencyTaskRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          agencyTaskRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(
          home: FieldOfficerShellScreen(enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Tap task card #102 to switch directly to FieldOperationScreen
    await tester.tap(find.byKey(const ValueKey('task-card-102')));
    await tester.pumpAndSettle();

    expect(find.text('Nhiệm vụ #102'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'FieldOperationScreen shows empty state when no task is selected',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyTaskRepositoryProvider
              .overrideWithValue(_FakeAgencyTaskRepository()),
        ],
        child: MaterialApp(
          home: FieldOperationScreen(
            enableMapTiles: false,
            onSelectTaskTab: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chưa chọn nhiệm vụ'), findsOneWidget);
    expect(find.text('Mở Danh sách công việc'), findsOneWidget);
    expect(find.textContaining('Danh sách công việc'), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'FieldOperationScreen updates progress, validates return dialog, and launches maps',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final launchedUrls = <String>[];
    const urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(urlLauncherChannel, (call) async {
      if (call.method == 'launch' || call.method == 'launchUrl') {
        final args = call.arguments;
        if (args is Map && args['url'] is String) {
          launchedUrls.add(args['url'] as String);
        }
        return true;
      }
      if (call.method == 'canLaunch' || call.method == 'canLaunchUrl') {
        return true;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(urlLauncherChannel, null);
    });

    final fakeRepo = _FakeAgencyTaskRepository();
    final task = fakeRepo.tasks.firstWhere((t) => t.id == 102);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyTaskRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: MaterialApp(
          home: FieldOperationScreen(
            selectedTask: task,
            enableMapTiles: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Directions button launches Google Maps URL with exact coordinates
    final navBtn = find.byKey(const ValueKey('navigate-maps-button'));
    await tester.ensureVisible(navBtn);
    await tester.tap(navBtn);
    await tester.pumpAndSettle();
    expect(
      launchedUrls,
      contains(
        'https://www.google.com/maps/dir/?api=1&destination=${task.lat},${task.lng}',
      ),
    );

    // Camera-only photo button present, no gallery option
    expect(find.byKey(const ValueKey('capture-camera-button')), findsOneWidget);
    expect(find.textContaining('Chọn từ thư viện'), findsNothing);

    // Update progress slider & save
    final sliderFinder = find.byKey(const ValueKey('progress-slider'));
    await tester.scrollUntilVisible(
      sliderFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final slider = tester.widget<Slider>(sliderFinder);
    expect(slider.divisions, 20);
    slider.onChanged!(75);
    await tester.pump();
    expect(find.text('75%'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('progress-note-field')),
      'Đã thay bóng đèn mới',
    );
    final saveBtn = find.byKey(const ValueKey('save-progress-button'));
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(fakeRepo.progressCalls.length, 1);
    expect(fakeRepo.progressCalls.first.taskId, 102);
    expect(fakeRepo.progressCalls.first.progressPercent, 75);
    expect(fakeRepo.progressCalls.first.note, 'Đã thay bóng đèn mới');

    // Return task dialog validation (<5 chars rejected, >=5 chars submitted)
    final returnBtn = find.byKey(const ValueKey('return-task-button'));
    await tester.scrollUntilVisible(
      returnBtn,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(returnBtn);
    await tester.tap(returnBtn);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('return-reason-field')),
      'Sai',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-return-button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Vui lòng nhập lý do tối thiểu 5 ký tự'),
      findsOneWidget,
    );
    expect(fakeRepo.returnCalls, isEmpty);

    await tester.enterText(
      find.byKey(const ValueKey('return-reason-field')),
      'Không thuộc phạm vi chiếu sáng công cộng',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-return-button')));
    await tester.pumpAndSettle();

    expect(fakeRepo.returnCalls.length, 1);
    expect(fakeRepo.returnCalls.first.taskId, 102);
    expect(
      fakeRepo.returnCalls.first.reason,
      'Không thuộc phạm vi chiếu sáng công cộng',
    );
    expect(find.text('Chưa chọn nhiệm vụ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
