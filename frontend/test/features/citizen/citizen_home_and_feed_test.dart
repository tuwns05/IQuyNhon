import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_mvvm_riverpod/constants/app_strings.dart';
import 'package:flutter_mvvm_riverpod/constants/assets.dart';
import 'package:flutter_mvvm_riverpod/constants/domain_enums.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/model/auth_user.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/state/authentication_state.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/view_model/authentication_view_model.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/model/citizen_report_models.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/model/feed_models.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/model/news_article.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/provider/feed_providers.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/repository/citizen_report_repository.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/citizen_home_screen.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/citizen_shell_screen.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/community_feed_screen.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/fullscreen_map_screen.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/widgets/news_carousel_card.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/widgets/quy_nhon_hero_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthViewModel extends AuthViewModel {
  @override
  FutureOr<AuthenticationState> build() async => const AuthenticationState(
        status: AuthStatus.authenticated,
        user: AuthUser(
          id: '1',
          fullName: 'Người dân mẫu',
          email: 'citizen@iquynhon.vn',
          role: UserRole.citizen,
        ),
      );
}

class _FakeCitizenReportRepository extends Fake
    implements CitizenReportRepository {
  @override
  Future<MyReportsPage> getMyReports({
    ReportStatus? status,
    int page = 1,
    int limit = 20,
    CancelToken? cancelToken,
  }) async =>
      const MyReportsPage(
        items: [],
        meta: PaginationMeta(),
      );
}

class _FakeFeedRepository implements FeedRepository {
  final List<FeedReport> _reports = [
    FeedReport(
      id: 1,
      title: 'Hố ga mất nắp đường Nguyễn Tất Thành',
      lat: 13.7792,
      lng: 109.2332,
      address: '124 Nguyễn Tất Thành, Quy Nhơn',
      wardName: 'Quy Nhơn',
      description: 'Hố ga không có nắp đậy nguy hiểm cho người đi đường.',
      status: ReportStatus.inProgress,
      reportType: ReportType.urgent,
      categoryName: 'Hạ tầng giao thông',
      assignedAgencyName: 'Giao thông và hạ tầng đường bộ',
      upvoteCount: 14,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    FeedReport(
      id: 2,
      title: 'Ổ gà lớn ngập nước đường Lê Hồng Phong',
      lat: 13.7535,
      lng: 109.2142,
      address: '45 Lê Hồng Phong, Quy Nhơn Nam',
      wardName: 'Quy Nhơn Nam',
      description: 'Nước đọng sâu sau mưa lớn gây khó khăn cho xe máy.',
      status: ReportStatus.resolved,
      categoryName: 'Hạ tầng giao thông',
      assignedAgencyName: 'Giao thông và hạ tầng đường bộ',
      upvoteCount: 9,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
    FeedReport(
      id: 3,
      title: 'Đèn đường không sáng đường Xuân Diệu',
      lat: 13.7805,
      lng: 109.2325,
      address: '80 Xuân Diệu, Quy Nhơn',
      wardName: 'Quy Nhơn',
      description: 'Dãy đèn chiếu sáng ven biển bị tắt suốt 3 đêm.',
      status: ReportStatus.resolved,
      categoryName: 'Chiếu sáng công cộng',
      assignedAgencyName: 'Chiếu sáng công cộng',
      upvoteCount: 5,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  @override
  Future<FeedReportsPage> getFeedReports({
    int page = 1,
    int limit = 20,
    ReportStatus? status,
    String? search,
    CancelToken? cancelToken,
  }) async {
    final q = (search ?? '').trim().toLowerCase();
    final filtered = _reports.where((r) {
      if (status != null && r.status != status) return false;
      if (q.isNotEmpty &&
          !r.title.toLowerCase().contains(q) &&
          !r.address.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    final counts = <String, int>{};
    for (final r in _reports) {
      counts[r.status.apiValue] = (counts[r.status.apiValue] ?? 0) + 1;
    }

    return FeedReportsPage(
      items: filtered,
      statusCounts: counts,
    );
  }

  @override
  Future<List<FeedReport>> getMapMarkers({
    required double minLat,
    required double minLng,
    required double maxLat,
    required double maxLng,
    ReportStatus? status,
    ReportType? reportType,
    int limit = 200,
    CancelToken? cancelToken,
  }) async {
    return _reports.where((r) {
      if (status != null && r.status != status) return false;
      if (reportType != null && r.reportType != reportType) return false;
      return r.lat >= minLat &&
          r.lat <= maxLat &&
          r.lng >= minLng &&
          r.lng <= maxLng;
    }).toList();
  }
}

void main() {
  testWidgets(
      'mobile CitizenHomeScreen taps mini-map card to open FullScreenMapScreen',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          feedRepositoryProvider.overrideWithValue(_FakeFeedRepository()),
        ],
        child: MaterialApp(
          home: CitizenHomeScreen(
            enableMapTiles: false,
            onOpenReportsTab: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.mapCardTitle), findsOneWidget);
    expect(find.text(AppStrings.mapExpandHint), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    final heroImageFinder = find.descendant(
      of: find.byType(QuyNhonHeroHeader),
      matching: find.byType(Image),
    );
    expect(heroImageFinder, findsOneWidget);
    final heroImage = tester.widget<Image>(heroImageFinder);
    expect(heroImage.image, const AssetImage(Assets.quyNhonHeroBg));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('home-map-preview-tap')));
    await tester.pumpAndSettle();

    expect(find.byType(FullScreenMapScreen), findsOneWidget);
    expect(find.textContaining(AppStrings.mapFullscreenTitle), findsOneWidget);
  });

  testWidgets('mobile CommunityFeedScreen filters by status chip and search',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          feedRepositoryProvider.overrideWithValue(_FakeFeedRepository()),
        ],
        child: const MaterialApp(
          home: CommunityFeedScreen(enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Tất cả (3)'), findsOneWidget);
    final resolvedChip = find.textContaining('Đã giải quyết (2)');
    final chipScrollable = find.descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    );
    await tester.drag(chipScrollable.first, const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.ensureVisible(resolvedChip);
    await tester.pumpAndSettle();
    await tester.tap(resolvedChip);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ổ gà lớn ngập nước'), findsOneWidget);
    expect(find.textContaining('Hố ga mất nắp'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Xuân Diệu');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.textContaining('Đèn đường không sáng'), findsOneWidget);
    expect(find.textContaining('Ổ gà lớn ngập nước'), findsNothing);
  });

  testWidgets('web CitizenShellScreen renders NavigationRail and split-view',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
          feedRepositoryProvider.overrideWithValue(_FakeFeedRepository()),
          citizenReportRepositoryProvider
              .overrideWithValue(_FakeCitizenReportRepository()),
        ],
        child: const MaterialApp(
          home: CitizenShellScreen(enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BottomAppBar), findsNothing);
    expect(find.text('124 Nguyễn Tất Thành, Quy Nhơn'), findsOneWidget);
    expect(
      find.text('Hố ga không có nắp đậy nguy hiểm cho người đi đường.'),
      findsOneWidget,
    );
    expect(find.text('Đang xử lý'), findsOneWidget);
    expect(find.byType(NewsCarouselCard), findsOneWidget);
    expect(find.text(kQuyNhonNewsArticles.first.title), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(AppStrings.navCommunityFeed).first);
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark theme renders CitizenHomeScreen cleanly', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          feedRepositoryProvider.overrideWithValue(_FakeFeedRepository()),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: CitizenHomeScreen(
            enableMapTiles: false,
            onOpenReportsTab: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.mapCardTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'FullScreenMapScreen fills 400x858 mobile viewport with controls at bottom',
      (tester) async {
    tester.view.physicalSize = const Size(400, 858);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          feedRepositoryProvider.overrideWithValue(_FakeFeedRepository()),
        ],
        child: MaterialApp(
          home: CitizenHomeScreen(
            enableMapTiles: false,
            onOpenReportsTab: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('home-map-preview-tap')));
    await tester.pumpAndSettle();

    expect(find.byType(FullScreenMapScreen), findsOneWidget);
    expect(tester.getSize(find.byType(FlutterMap)), const Size(400, 858));
    expect(
      tester.getCenter(find.byTooltip('Về trung tâm Quy Nhơn')).dy,
      greaterThan(400),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile CitizenHomeScreen renders NewsCarouselCard below reports',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          feedRepositoryProvider.overrideWithValue(_FakeFeedRepository()),
        ],
        child: MaterialApp(
          home: CitizenHomeScreen(
            enableMapTiles: false,
            onOpenReportsTab: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byType(NewsCarouselCard),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.byType(NewsCarouselCard), findsOneWidget);
    expect(find.text(kQuyNhonNewsArticles.first.title), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
