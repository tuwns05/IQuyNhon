import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_mvvm_riverpod/constants/domain_enums.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/model/auth_user.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/state/authentication_state.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/view_model/authentication_view_model.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/model/citizen_report_models.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/repository/citizen_report_repository.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/create_report_screen.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/my_reports_screen.dart';
import 'package:flutter_mvvm_riverpod/features/common/location/device_location_service.dart';
import 'package:flutter_mvvm_riverpod/features/report_detail/ui/report_detail_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

class _FakeDeviceLocationService extends DeviceLocationService {
  _FakeDeviceLocationService(this.result);

  DeviceLocationResult result;
  int callCount = 0;

  @override
  Future<DeviceLocationResult> requestAndFetchCurrentLocation() async {
    callCount += 1;
    return result;
  }
}

class _FakeAuthViewModel extends AuthViewModel {
  @override
  FutureOr<AuthenticationState> build() async => const AuthenticationState(
        status: AuthStatus.authenticated,
        user: AuthUser(
          id: '10',
          fullName: 'Nguyễn Văn Dân',
          email: 'dan@iquynhon.vn',
          role: UserRole.citizen,
        ),
      );
}

class _FakeCitizenReportRepository implements CitizenReportRepository {
  _FakeCitizenReportRepository({
    List<ReportDetail>? initialReports,
    this.nearbyDuplicates = const [],
  }) : reports = List<ReportDetail>.from(initialReports ?? _defaultReports());

  List<ReportDetail> reports;
  List<NearbyDuplicate> nearbyDuplicates;

  bool reverseGeocodeCalled = false;
  CreateReportRequest? lastCreateRequest;
  UpdateReportRequest? lastUpdateRequest;
  int? lastCancelledId;
  String? lastCancelledNote;
  ReportStatus? lastFilterStatus;
  int? lastUpvotedId;
  int? lastUnupvotedId;
  int? lastRatedId;
  int? lastRating;
  String? lastFeedbackNote;
  int? lastReopenedId;
  String? lastReopenReason;

  static List<ReportDetail> _defaultReports() {
    final now = DateTime.now();
    return [
      ReportDetail(
        id: 101,
        title: 'Hố ga mất nắp đường Nguyễn Tất Thành',
        description: 'Hố ga không có nắp đậy, rất nguy hiểm cho người đi xe máy.',
        lat: 13.7792,
        lng: 109.2332,
        address: '124 Nguyễn Tất Thành',
        wardName: 'Quy Nhơn',
        status: ReportStatus.pending,
        reportType: ReportType.urgent,
        categoryId: 1,
        categoryName: 'Giao thông',
        citizenId: 10,
        citizenName: 'Nguyễn Văn Dân',
        upvoteCount: 3,
        hasUpvoted: false,
        createdAt: now.subtract(const Duration(hours: 1)),
        logs: [
          ReportLogItem(
            id: 1,
            status: ReportStatus.pending,
            note: 'Công dân đã gửi phản ánh',
            updatedByName: 'Nguyễn Văn Dân',
            createdAt: now.subtract(const Duration(hours: 1)),
          ),
        ],
      ),
      ReportDetail(
        id: 102,
        title: 'Đèn đường hỏng khu vực Xuân Diệu',
        description: 'Ba bóng đèn liên tiếp bị tắt vào ban đêm.',
        lat: 13.7805,
        lng: 109.2325,
        address: '80 Xuân Diệu',
        wardName: 'Quy Nhơn',
        status: ReportStatus.resolved,
        priority: ReportPriority.medium,
        progressPercent: 100,
        categoryId: 2,
        categoryName: 'Chiếu sáng',
        citizenId: 10,
        citizenName: 'Nguyễn Văn Dân',
        assignedAgencyName: 'Chiếu sáng công cộng',
        handledByName: 'Trần Cán Bộ',
        upvoteCount: 7,
        hasUpvoted: false,
        createdAt: now.subtract(const Duration(days: 2)),
        resolvedAt: now.subtract(const Duration(hours: 3)),
        logs: [
          ReportLogItem(
            id: 10,
            status: ReportStatus.resolved,
            progressPercent: 100,
            note: 'Đã thay bóng đèn mới',
            updatedByName: 'Trần Cán Bộ',
            createdAt: now.subtract(const Duration(hours: 3)),
          ),
          ReportLogItem(
            id: 9,
            status: ReportStatus.inProgress,
            progressPercent: 50,
            note: 'Đang kiểm tra đường dây',
            updatedByName: 'Trần Cán Bộ',
            createdAt: now.subtract(const Duration(days: 1)),
          ),
        ],
      ),
    ];
  }

  @override
  Future<List<ReportCategory>> getCategories({CancelToken? cancelToken}) async {
    return const [
      ReportCategory(id: 1, name: 'Giao thông', defaultAgencyId: 2),
      ReportCategory(id: 2, name: 'Chiếu sáng', defaultAgencyId: 3),
    ];
  }

  @override
  Future<ReverseGeoResult> reverseGeocode({
    required double lat,
    required double lng,
    bool checkDuplicate = true,
    int radiusMeters = 50,
  }) async {
    reverseGeocodeCalled = true;
    return ReverseGeoResult(
      isWithinQuyNhon: true,
      lat: lat,
      lng: lng,
      wardName: 'Quy Nhơn',
      formattedArea: 'Phường Quy Nhơn, Khu vực Quy Nhơn',
      nearbyDuplicates: nearbyDuplicates,
    );
  }

  @override
  Future<UploadedMedia> uploadMedia({
    required Uint8List bytes,
    required String filename,
    String? mimeType,
  }) async {
    return UploadedMedia(
      url: 'https://cdn.iquynhon.vn/uploads/$filename',
      thumbnailUrl: 'https://cdn.iquynhon.vn/thumbs/$filename',
      mediaType: 'image',
      mimeType: mimeType ?? 'image/jpeg',
      size: bytes.length,
    );
  }

  @override
  Future<ReportDetail> createReport(CreateReportRequest request) async {
    lastCreateRequest = request;
    final created = ReportDetail(
      id: 999,
      title: request.title,
      description: request.description,
      lat: request.lat,
      lng: request.lng,
      address: request.address,
      wardName: 'Quy Nhơn',
      beforeImages: request.beforeImages,
      thumbnailUrl: request.thumbnailUrl,
      isAnonymous: request.isAnonymous,
      status: ReportStatus.pending,
      categoryId: request.categoryId,
      citizenId: 10,
      createdAt: DateTime.now(),
    );
    reports.insert(0, created);
    return created;
  }

  @override
  Future<ReportDetail> updateReport(
    int id,
    UpdateReportRequest request,
  ) async {
    lastUpdateRequest = request;
    final existing = reports.firstWhere((r) => r.id == id);
    final updated = ReportDetail(
      id: existing.id,
      title: request.title ?? existing.title,
      description: request.description ?? existing.description,
      lat: request.lat ?? existing.lat,
      lng: request.lng ?? existing.lng,
      address: request.address ?? existing.address,
      wardName: existing.wardName,
      status: existing.status,
      categoryId: request.categoryId ?? existing.categoryId,
      citizenId: existing.citizenId,
      createdAt: existing.createdAt,
      logs: existing.logs,
    );
    reports = reports.map((r) => r.id == id ? updated : r).toList();
    return updated;
  }

  @override
  Future<ReportDetail> cancelReport(int id, {String? note}) async {
    lastCancelledId = id;
    lastCancelledNote = note;
    final existing = reports.firstWhere((r) => r.id == id);
    final cancelled = existing.copyWith(status: ReportStatus.cancelled);
    reports = reports.map((r) => r.id == id ? cancelled : r).toList();
    return cancelled;
  }

  @override
  Future<MyReportsPage> getMyReports({
    ReportStatus? status,
    int page = 1,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    lastFilterStatus = status;
    final filtered = status == null
        ? reports
        : reports.where((r) => r.status == status).toList();
    return MyReportsPage(
      items: filtered,
      meta: PaginationMeta(
        page: page,
        limit: limit,
        total: filtered.length,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<ReportDetail> getReportDetail(
    int id, {
    CancelToken? cancelToken,
  }) async {
    return reports.firstWhere((r) => r.id == id);
  }

  @override
  Future<UpvoteResult> upvoteReport(int id) async {
    lastUpvotedId = id;
    final existing = reports.firstWhere((r) => r.id == id);
    final updated = existing.copyWith(
      upvoteCount: existing.upvoteCount + 1,
      hasUpvoted: true,
    );
    reports = reports.map((r) => r.id == id ? updated : r).toList();
    return UpvoteResult(
      reportId: id,
      upvoteCount: updated.upvoteCount,
      hasUpvoted: true,
    );
  }

  @override
  Future<UpvoteResult> removeUpvote(int id) async {
    lastUnupvotedId = id;
    final existing = reports.firstWhere((r) => r.id == id);
    final updated = existing.copyWith(
      upvoteCount: (existing.upvoteCount - 1).clamp(0, 99999),
      hasUpvoted: false,
    );
    reports = reports.map((r) => r.id == id ? updated : r).toList();
    return UpvoteResult(
      reportId: id,
      upvoteCount: updated.upvoteCount,
      hasUpvoted: false,
    );
  }

  @override
  Future<ReportDetail> rateReport(
    int id, {
    required int rating,
    String? feedbackNote,
  }) async {
    lastRatedId = id;
    lastRating = rating;
    lastFeedbackNote = feedbackNote;
    final existing = reports.firstWhere((r) => r.id == id);
    final updated = existing.copyWith(
      rating: rating,
      feedbackNote: feedbackNote,
      status: rating <= 2 ? ReportStatus.reopened : ReportStatus.closed,
    );
    reports = reports.map((r) => r.id == id ? updated : r).toList();
    return updated;
  }

  @override
  Future<ReportDetail> reopenReport(
    int id, {
    required String reopenReason,
    List<String> reopenImages = const [],
  }) async {
    lastReopenedId = id;
    lastReopenReason = reopenReason;
    final existing = reports.firstWhere((r) => r.id == id);
    final updated = existing.copyWith(
      status: ReportStatus.reopened,
      reopenReason: reopenReason,
      reopenImages: reopenImages,
    );
    reports = reports.map((r) => r.id == id ? updated : r).toList();
    return updated;
  }
}

void main() {
  testWidgets(
      'CreateReportScreen taps map for reverse geo, shows duplicate warning, and submits',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeCitizenReportRepository(
      nearbyDuplicates: const [
        NearbyDuplicate(
          id: 55,
          title: 'Hố ga sụt lún gần đó',
          status: ReportStatus.inProgress,
          address: '120 Nguyễn Tất Thành',
          distanceMeters: 18,
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          citizenReportRepositoryProvider.overrideWithValue(repo),
          deviceLocationServiceProvider.overrideWithValue(
            _FakeDeviceLocationService(
              const DeviceLocationResult(
                failure: LocationFailureReason.unavailable,
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: CreateReportScreen(enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FlutterMap));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(repo.reverseGeocodeCalled, isTrue);
    expect(find.byKey(const ValueKey('resolved-ward-chip')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('nearby-duplicates-banner')),
      findsOneWidget,
    );
    expect(find.textContaining('Hố ga sụt lún gần đó'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('category-dropdown-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giao thông').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('report-title-field')),
      'Nắp cống vỡ trên vỉa hè',
    );
    await tester.enterText(
      find.byKey(const ValueKey('report-address-field')),
      '122 Nguyễn Tất Thành',
    );
    await tester.enterText(
      find.byKey(const ValueKey('report-description-field')),
      'Nắp cống bị vỡ mảng lớn gây nguy hiểm cho người đi bộ.',
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('anonymous-switch')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('anonymous-switch')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('submit-report-button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submit-report-button')));
    await tester.pumpAndSettle();

    expect(repo.lastCreateRequest, isNotNull);
    expect(repo.lastCreateRequest!.title, 'Nắp cống vỡ trên vỉa hè');
    expect(repo.lastCreateRequest!.categoryId, 1);
    expect(repo.lastCreateRequest!.isAnonymous, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CreateReportScreen edit mode pre-fills and calls updateReport',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeCitizenReportRepository();
    final initial = repo.reports.first;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          citizenReportRepositoryProvider.overrideWithValue(repo),
          deviceLocationServiceProvider.overrideWithValue(
            _FakeDeviceLocationService(
              const DeviceLocationResult(
                failure: LocationFailureReason.unavailable,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: CreateReportScreen(
            initialReport: initial,
            enableMapTiles: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chỉnh sửa phản ánh'), findsOneWidget);
    expect(find.text(initial.title), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('report-title-field')),
      'Hố ga mất nắp (đã cập nhật)',
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('submit-report-button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submit-report-button')));
    await tester.pumpAndSettle();

    expect(repo.lastUpdateRequest, isNotNull);
    expect(repo.lastUpdateRequest!.title, 'Hố ga mất nắp (đã cập nhật)');
    expect(tester.takeException(), isNull);
  });

  testWidgets('MyReportsScreen lists reports, filters by status, and cancels pending',
      (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeCitizenReportRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          citizenReportRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: MyReportsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hố ga mất nắp đường Nguyễn Tất Thành'), findsOneWidget);
    expect(find.text('Đèn đường hỏng khu vực Xuân Diệu'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('my-report-filter-PENDING')));
    await tester.pumpAndSettle();
    expect(repo.lastFilterStatus, ReportStatus.pending);
    expect(find.text('Hố ga mất nắp đường Nguyễn Tất Thành'), findsOneWidget);
    expect(find.text('Đèn đường hỏng khu vực Xuân Diệu'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('cancel-report-101')));
    await tester.pumpAndSettle();
    expect(find.text('Hủy phản ánh?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('confirm-cancel-report-button')));
    await tester.pumpAndSettle();
    expect(repo.lastCancelledId, 101);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ReportDetailScreen shows timeline, toggles upvote, and handles rate & reopen sheets',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeCitizenReportRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          citizenReportRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: ReportDetailScreen(reportId: '102', enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đèn đường hỏng khu vực Xuân Diệu'), findsOneWidget);
    expect(find.text('Đang kiểm tra đường dây'), findsOneWidget);
    expect(find.text('Đã thay bóng đèn mới'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);

    // Upvote then remove upvote
    await tester.tap(find.byKey(const ValueKey('upvote-toggle-button')));
    await tester.pumpAndSettle();
    expect(repo.lastUpvotedId, 102);
    expect(find.text('Đã ủng hộ (8)'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('upvote-toggle-button')));
    await tester.pumpAndSettle();
    expect(repo.lastUnupvotedId, 102);
    expect(find.text('Ủng hộ phản ánh (7)'), findsOneWidget);

    // Open Rate sheet, pick 2 stars -> warning shown -> submit
    await tester.tap(find.byKey(const ValueKey('detail-rate-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rate-star-2')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('low-rating-reopen-warning')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('rate-feedback-field')),
      'Đèn lại tắt sau 1 ngày',
    );
    await tester.tap(find.byKey(const ValueKey('submit-rate-button')));
    await tester.pumpAndSettle();
    expect(repo.lastRatedId, 102);
    expect(repo.lastRating, 2);
    expect(repo.lastFeedbackNote, 'Đèn lại tắt sau 1 ngày');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ReportDetailScreen reopen sheet validates and submits reason',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeCitizenReportRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          citizenReportRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: ReportDetailScreen(reportId: '102', enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('detail-reopen-button')),
    );
    await tester.tap(find.byKey(const ValueKey('detail-reopen-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('submit-reopen-button')));
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập lý do yêu cầu xử lý lại'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('reopen-reason-field')),
      'Vấn đề vẫn chưa được khắc phục hoàn toàn',
    );
    await tester.tap(find.byKey(const ValueKey('submit-reopen-button')));
    await tester.pumpAndSettle();
    expect(repo.lastReopenedId, 102);
    expect(repo.lastReopenReason, 'Vấn đề vẫn chưa được khắc phục hoàn toàn');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ReportDetailScreen handles invalid reportId gracefully',
      (tester) async {
    final repo = _FakeCitizenReportRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          citizenReportRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: ReportDetailScreen(reportId: 'not-an-id', enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Mã phản ánh không hợp lệ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'CreateReportScreen fills current address and resolves ward on GPS button / field tap',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeCitizenReportRepository();
    final locationService = _FakeDeviceLocationService(
      const DeviceLocationResult(
        position: LatLng(13.7792, 109.2332),
        streetAddress: '124 Nguyễn Tất Thành, Quy Nhơn',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          citizenReportRepositoryProvider.overrideWithValue(repo),
          deviceLocationServiceProvider.overrideWithValue(locationService),
        ],
        child: const MaterialApp(
          home: CreateReportScreen(enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('report-address-field')));
    await tester.pumpAndSettle();

    expect(locationService.callCount, 1);
    expect(repo.reverseGeocodeCalled, isTrue);
    expect(find.text('124 Nguyễn Tất Thành, Quy Nhơn'), findsOneWidget);
    expect(find.byKey(const ValueKey('resolved-ward-chip')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'CreateReportScreen shows permission warning when location permission denied',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeCitizenReportRepository();
    final locationService = _FakeDeviceLocationService(
      const DeviceLocationResult(
        failure: LocationFailureReason.permissionDenied,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          citizenReportRepositoryProvider.overrideWithValue(repo),
          deviceLocationServiceProvider.overrideWithValue(locationService),
        ],
        child: const MaterialApp(
          home: CreateReportScreen(enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('use-current-location-button')));
    await tester.pumpAndSettle();

    expect(locationService.callCount, 1);
    expect(find.textContaining('cho phép (Allow)'), findsOneWidget);

    // User can still type manually afterwards.
    await tester.enterText(
      find.byKey(const ValueKey('report-address-field')),
      '10 Xuân Diệu',
    );
    await tester.pumpAndSettle();
    expect(find.text('10 Xuân Diệu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
