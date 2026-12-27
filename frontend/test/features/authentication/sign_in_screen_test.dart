import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_mvvm_riverpod/constants/app_strings.dart';
import 'package:flutter_mvvm_riverpod/constants/domain_enums.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/model/auth_user.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/sign_in_screen.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/state/authentication_state.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/view_model/authentication_view_model.dart';
import 'package:flutter_mvvm_riverpod/features/common/ui/providers/app_theme_mode_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeThemeMode extends AppThemeMode {
  @override
  Future<ThemeMode> build() async => ThemeMode.light;

  @override
  Future<void> updateMode(ThemeMode mode) async {
    state = AsyncData(mode);
  }
}

class _FakeAuthViewModel extends AuthViewModel {
  _FakeAuthViewModel({this.handler});

  final Future<AuthUser?> Function(String identifier, String password)? handler;
  bool committed = false;
  bool loggedOut = false;

  @override
  FutureOr<AuthenticationState> build() async =>
      const AuthenticationState(status: AuthStatus.unauthenticated);

  @override
  Future<AuthUser?> authenticateAndDeferCommit({
    required String identifier,
    required String password,
  }) async {
    final result = await handler?.call(identifier, password);
    if (result == null) {
      state = const AsyncData(
        AuthenticationState(
          status: AuthStatus.unauthenticated,
          errorMessage: 'Sai mật khẩu',
        ),
      );
    }
    return result;
  }

  @override
  void commitAuthenticatedUser(AuthUser user) {
    committed = true;
    state = AsyncData(
      AuthenticationState(status: AuthStatus.authenticated, user: user),
    );
  }

  @override
  Future<void> logout() async {
    loggedOut = true;
    state = const AsyncData(
      AuthenticationState(status: AuthStatus.unauthenticated),
    );
  }
}

Widget _wrapSignIn({
  required _FakeAuthViewModel vm,
  Brightness brightness = Brightness.light,
  bool disableAnimations = false,
  Size size = const Size(360, 780),
}) {
  return ProviderScope(
    overrides: [
      authViewModelProvider.overrideWith(() => vm),
      appThemeModeProvider.overrideWith(_FakeThemeMode.new),
    ],
    child: MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: disableAnimations,
        ),
        child: const SignInScreen(),
      ),
    ),
  );
}

void main() {
  testWidgets('renders cleanly in light and dark themes at mobile width',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final brightness in [Brightness.light, Brightness.dark]) {
      await tester.pumpWidget(
        _wrapSignIn(vm: _FakeAuthViewModel(), brightness: brightness),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.signInWelcomeHeading), findsOneWidget);
      expect(find.text(AppStrings.signIn), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('blinking eye button toggles password visibility and label',
      (tester) async {
    await tester.pumpWidget(_wrapSignIn(vm: _FakeAuthViewModel()));
    await tester.pumpAndSettle();

    final passwordField = find.byType(TextField).last;
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
    expect(find.byTooltip(AppStrings.showPassword), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.showPassword));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);
    expect(find.byTooltip(AppStrings.hidePassword), findsOneWidget);
  });

  testWidgets('wrong password displays error with remaining tries',
      (tester) async {
    final vm = _FakeAuthViewModel(handler: (_, __) async => null);
    await tester.pumpWidget(_wrapSignIn(vm: vm));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'citizen@iquynhon.vn',
    );
    await tester.enterText(find.byType(TextField).last, 'wrong-pass');
    await tester.tap(find.text(AppStrings.signIn));
    await tester.pumpAndSettle();

    expect(find.textContaining('còn 2 lần thử'), findsOneWidget);
    expect(vm.committed, isFalse);
  });

  testWidgets('successful login transitions to welcome pane and commits',
      (tester) async {
    const user = AuthUser(
      id: '1',
      fullName: 'Người dân mẫu',
      email: 'citizen@iquynhon.vn',
      role: UserRole.citizen,
    );
    final vm = _FakeAuthViewModel(handler: (_, __) async => user);
    await tester.pumpWidget(
      _wrapSignIn(vm: vm, disableAnimations: true),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'citizen@iquynhon.vn',
    );
    await tester.enterText(find.byType(TextField).last, 'QuyNhon@123');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.textContaining('Chào mừng, Người dân mẫu'), findsOneWidget);
    await tester.tap(find.text(AppStrings.continueToApp));
    await tester.pump();
    expect(vm.committed, isTrue);
  });
}
