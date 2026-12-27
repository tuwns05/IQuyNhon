import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_mvvm_riverpod/constants/app_strings.dart';
import 'package:flutter_mvvm_riverpod/constants/domain_enums.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/model/auth_user.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/register_screen.dart';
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
  String? lastFullName;
  String? lastPhone;
  String? lastEmail;
  String? lastWard;

  @override
  FutureOr<AuthenticationState> build() async =>
      const AuthenticationState(status: AuthStatus.unauthenticated);

  @override
  Future<AuthUser?> registerAndDeferCommit({
    required String fullName,
    required String password,
    String? phone,
    String? email,
    String? homeWard,
  }) async {
    lastFullName = fullName;
    lastPhone = phone;
    lastEmail = email;
    lastWard = homeWard;
    return AuthUser(
      id: '9',
      fullName: fullName,
      phone: phone,
      email: email,
      role: UserRole.citizen,
    );
  }
}

void main() {
  testWidgets('requires phone or email and submits valid citizen registration',
      (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = _FakeAuthViewModel();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(() => vm),
          appThemeModeProvider.overrideWith(_FakeThemeMode.new),
        ],
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(420, 1000),
              disableAnimations: true,
            ),
            child: RegisterScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Missing phone & email shows error.
    await tester.enterText(find.byType(TextField).at(0), 'Nguyễn Văn A');
    await tester.enterText(find.byType(TextField).at(3), 'Password@123');
    await tester.enterText(find.byType(TextField).at(4), 'Password@123');
    await tester.tap(find.text(AppStrings.register).last);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.validatorRequirePhoneOrEmail), findsOneWidget);

    // Provide phone and submit.
    await tester.enterText(find.byType(TextField).at(1), '0901234567');
    await tester.tap(find.text(AppStrings.register).last);
    await tester.pumpAndSettle();

    expect(vm.lastFullName, 'Nguyễn Văn A');
    expect(vm.lastPhone, '0901234567');
    expect(
      find.textContaining('${AppStrings.registerWelcomeTitle}, Nguyễn Văn A'),
      findsOneWidget,
    );
  });
}
