import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../constants/domain_enums.dart';
import '../features/authentication/ui/register_screen.dart';
import '../features/authentication/ui/sign_in_screen.dart';
import '../features/authentication/ui/state/authentication_state.dart';
import '../features/authentication/ui/view_model/authentication_view_model.dart';
import '../features/citizen/ui/citizen_shell_screen.dart';
import '../features/dispatcher/ui/dispatcher_shell_screen.dart';
import '../features/field_officer/ui/field_officer_shell_screen.dart';
import '../features/news/ui/public_dashboard_screen.dart';
import '../features/profile/ui/appearances_screen.dart';
import '../features/report_detail/ui/report_detail_screen.dart';
import 'routes.dart';

part 'router.g.dart';

enum SlideDirection {
  right,
  left,
  up,
  down,
}

extension GoRouterStateExtension on GoRouterState {
  SlideRouteTransition slidePage(
    Widget child, {
    SlideDirection direction = SlideDirection.left,
  }) {
    return SlideRouteTransition(
      key: pageKey,
      child: child,
      direction: direction,
    );
  }
}

class SlideRouteTransition extends CustomTransitionPage<void> {
  SlideRouteTransition({
    required super.key,
    required super.child,
    SlideDirection direction = SlideDirection.left,
  }) : super(
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curve = CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            );

            final begin = switch (direction) {
              SlideDirection.right => const Offset(-1.0, 0.0),
              SlideDirection.left => const Offset(1.0, 0.0),
              SlideDirection.up => const Offset(0.0, 1.0),
              SlideDirection.down => const Offset(0.0, -1.0),
            };

            return SlideTransition(
              position: Tween(begin: begin, end: Offset.zero).animate(curve),
              child: child,
            );
          },
        );
}

String homeRouteForRole(UserRole role) {
  return switch (role) {
    UserRole.citizen => Routes.citizen,
    UserRole.dispatcher => Routes.dispatcher,
    UserRole.agency => Routes.officer,
  };
}

String? resolveAuthRedirect({
  required AuthenticationState authState,
  required String location,
}) {
  if (authState.status == AuthStatus.initial) {
    return null;
  }

  final isPublicOrAuthRoute = location == Routes.publicHome ||
      location == Routes.login ||
      location == Routes.register;

  if (!authState.isAuthenticated) {
    return isPublicOrAuthRoute ? null : Routes.publicHome;
  }

  final roleHome = homeRouteForRole(authState.user!.role);
  if (location == '/' || isPublicOrAuthRoute) {
    return roleHome;
  }

  final isRoleRootMismatch =
      (location.startsWith(Routes.citizen) && roleHome != Routes.citizen) ||
          (location.startsWith(Routes.dispatcher) &&
              roleHome != Routes.dispatcher) ||
          (location.startsWith(Routes.officer) && roleHome != Routes.officer);

  if (isRoleRootMismatch) {
    return roleHome;
  }

  return null;
}

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final authListenable = ValueNotifier<AuthenticationState>(
    ref.read(authStateProvider),
  );

  ref.listen<AuthenticationState>(authStateProvider, (_, next) {
    authListenable.value = next;
  });

  final goRouter = GoRouter(
    initialLocation: Routes.publicHome,
    refreshListenable: authListenable,
    redirect: (context, state) {
      return resolveAuthRedirect(
        authState: authListenable.value,
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: Routes.publicHome,
        pageBuilder: (context, state) =>
            state.slidePage(const PublicDashboardScreen()),
      ),
      GoRoute(
        path: Routes.login,
        pageBuilder: (context, state) => state.slidePage(const SignInScreen()),
      ),
      GoRoute(
        path: Routes.register,
        pageBuilder: (context, state) =>
            state.slidePage(const RegisterScreen()),
      ),
      GoRoute(
        path: Routes.citizen,
        pageBuilder: (context, state) =>
            state.slidePage(const CitizenShellScreen()),
      ),
      GoRoute(
        path: Routes.dispatcher,
        pageBuilder: (context, state) =>
            state.slidePage(const DispatcherShellScreen()),
      ),
      GoRoute(
        path: Routes.officer,
        pageBuilder: (context, state) =>
            state.slidePage(const FieldOfficerShellScreen()),
      ),
      GoRoute(
        path: Routes.reportDetail,
        pageBuilder: (context, state) {
          final reportId = state.pathParameters['id'] ?? '';
          return state.slidePage(ReportDetailScreen(reportId: reportId));
        },
      ),
      GoRoute(
        path: Routes.appearances,
        pageBuilder: (context, state) =>
            state.slidePage(const AppearancesScreen()),
      ),
    ],
  );

  ref.onDispose(() {
    goRouter.dispose();
    authListenable.dispose();
  });

  return goRouter;
}
