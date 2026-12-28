import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_mvvm_riverpod/constants/app_strings.dart';
import 'package:flutter_mvvm_riverpod/constants/assets.dart';
import 'package:flutter_mvvm_riverpod/constants/domain_enums.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/model/auth_user.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/state/authentication_state.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/view_model/authentication_view_model.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/citizen_home_screen.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/citizen_shell_screen.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/community_feed_screen.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/fullscreen_map_screen.dart';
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

void main() {
  testWidgets(
      'mobile CitizenHomeScreen taps mini-map card to open FullScreenMapScreen',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: CitizenHomeScreen(
          enableMapTiles: false,
          onOpenReportsTab: () {},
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
      const MaterialApp(
        home: CommunityFeedScreen(enableMapTiles: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Tất cả (5)'), findsOneWidget);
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
        ],
        child: const MaterialApp(
          home: CitizenShellScreen(enableMapTiles: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BottomAppBar), findsNothing);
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
      MaterialApp(
        theme: ThemeData.dark(),
        home: CitizenHomeScreen(
          enableMapTiles: false,
          onOpenReportsTab: () {},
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
      MaterialApp(
        home: CitizenHomeScreen(
          enableMapTiles: false,
          onOpenReportsTab: () {},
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
}
