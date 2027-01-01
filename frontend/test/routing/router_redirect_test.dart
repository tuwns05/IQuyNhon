import 'package:flutter_mvvm_riverpod/constants/domain_enums.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/model/auth_user.dart';
import 'package:flutter_mvvm_riverpod/features/authentication/ui/state/authentication_state.dart';
import 'package:flutter_mvvm_riverpod/routing/router.dart';
import 'package:flutter_mvvm_riverpod/routing/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AuthUser userWithRole(UserRole role) {
    return AuthUser(
      id: 'u1',
      fullName: 'Nguyen Van A',
      role: role,
    );
  }

  group('resolveAuthRedirect', () {
    test('does not redirect while auth state is initial', () {
      const state = AuthenticationState(status: AuthStatus.initial);
      expect(
        resolveAuthRedirect(authState: state, location: Routes.citizen),
        isNull,
      );
    });

    test('redirects unauthenticated users to /public except auth routes', () {
      const state = AuthenticationState(status: AuthStatus.unauthenticated);
      expect(
        resolveAuthRedirect(authState: state, location: Routes.publicHome),
        isNull,
      );
      expect(
        resolveAuthRedirect(authState: state, location: Routes.login),
        isNull,
      );
      expect(
        resolveAuthRedirect(authState: state, location: Routes.register),
        isNull,
      );
      expect(
        resolveAuthRedirect(authState: state, location: Routes.citizen),
        Routes.publicHome,
      );
      expect(
        resolveAuthRedirect(
          authState: state,
          location: Routes.reportDetailPath('abc'),
        ),
        Routes.publicHome,
      );
    });

    test('redirects authenticated users to their role home', () {
      final cases = {
        UserRole.citizen: Routes.citizen,
        UserRole.dispatcher: Routes.dispatcher,
        UserRole.agency: Routes.officer,
      };

      for (final entry in cases.entries) {
        final state = AuthenticationState(
          status: AuthStatus.authenticated,
          user: userWithRole(entry.key),
        );

        expect(
          resolveAuthRedirect(authState: state, location: Routes.login),
          entry.value,
        );
        expect(
          resolveAuthRedirect(authState: state, location: Routes.register),
          entry.value,
        );
        expect(
          resolveAuthRedirect(authState: state, location: entry.value),
          isNull,
        );
        expect(
          resolveAuthRedirect(
            authState: state,
            location: Routes.reportDetailPath('demo-001'),
          ),
          isNull,
        );
      }
    });

    test('prevents accessing another role route prefix', () {
      final citizenState = AuthenticationState(
        status: AuthStatus.authenticated,
        user: userWithRole(UserRole.citizen),
      );
      expect(
        resolveAuthRedirect(
          authState: citizenState,
          location: Routes.dispatcher,
        ),
        Routes.citizen,
      );
      expect(
        resolveAuthRedirect(
          authState: citizenState,
          location: Routes.officer,
        ),
        Routes.citizen,
      );
    });
  });
}
