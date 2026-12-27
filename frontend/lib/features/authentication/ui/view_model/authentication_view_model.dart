import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../utils/utils.dart';
import '../../model/auth_user.dart';
import '../../repository/authentication_repository.dart';
import '../state/authentication_state.dart';

part 'authentication_view_model.g.dart';

@Riverpod(keepAlive: true)
class AuthViewModel extends _$AuthViewModel {
  @override
  FutureOr<AuthenticationState> build() async {
    final repository = ref.read(authenticationRepositoryProvider);
    final hasToken = await repository.hasStoredToken();
    if (!hasToken) {
      return const AuthenticationState(status: AuthStatus.unauthenticated);
    }

    try {
      final user = await repository.getMe();
      return AuthenticationState(
        status: AuthStatus.authenticated,
        user: user,
      );
    } catch (_) {
      await repository.clearSession();
      return const AuthenticationState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    final user = await authenticateAndDeferCommit(
      identifier: identifier,
      password: password,
    );
    if (user == null) return false;
    commitAuthenticatedUser(user);
    return true;
  }

  /// Calls POST /auth/login and stores tokens, keeping authState unauthenticated
  /// until [commitAuthenticatedUser] is called so the #062 success check and
  /// welcome slide-in transition can play before GoRouter redirects.
  Future<AuthUser?> authenticateAndDeferCommit({
    required String identifier,
    required String password,
  }) async {
    try {
      final user = await ref.read(authenticationRepositoryProvider).login(
            identifier: identifier,
            password: password,
          );
      return user;
    } catch (error) {
      state = AsyncData(
        AuthenticationState(
          status: AuthStatus.unauthenticated,
          errorMessage: Utils.getErrorMessage(error),
        ),
      );
      return null;
    }
  }

  Future<bool> register({
    required String fullName,
    required String password,
    String? phone,
    String? email,
    String? homeWard,
  }) async {
    final user = await registerAndDeferCommit(
      fullName: fullName,
      password: password,
      phone: phone,
      email: email,
      homeWard: homeWard,
    );
    if (user == null) {
      return state.value?.errorMessage == null;
    }
    commitAuthenticatedUser(user);
    return true;
  }

  /// Calls POST /auth/register and stores tokens, deferring router redirect
  /// until [commitAuthenticatedUser] is called.
  Future<AuthUser?> registerAndDeferCommit({
    required String fullName,
    required String password,
    String? phone,
    String? email,
    String? homeWard,
  }) async {
    try {
      final user = await ref.read(authenticationRepositoryProvider).register(
            fullName: fullName,
            password: password,
            phone: phone,
            email: email,
            homeWard: homeWard,
          );
      return user;
    } catch (error) {
      state = AsyncData(
        AuthenticationState(
          status: AuthStatus.unauthenticated,
          errorMessage: Utils.getErrorMessage(error),
        ),
      );
      return null;
    }
  }

  void commitAuthenticatedUser(AuthUser user) {
    state = AsyncData(
      AuthenticationState(
        status: AuthStatus.authenticated,
        user: user,
      ),
    );
  }

  Future<void> refreshMe() async {
    try {
      final user = await ref.read(authenticationRepositoryProvider).getMe();
      state = AsyncData(
        AuthenticationState(
          status: AuthStatus.authenticated,
          user: user,
        ),
      );
    } catch (_) {
      await forceLogout();
    }
  }

  Future<void> logout() async {
    state = const AsyncValue.loading();
    await ref.read(authenticationRepositoryProvider).logout();
    state = const AsyncData(
      AuthenticationState(status: AuthStatus.unauthenticated),
    );
  }

  Future<void> forceLogout() async {
    await ref.read(authenticationRepositoryProvider).clearSession();
    state = const AsyncData(
      AuthenticationState(status: AuthStatus.unauthenticated),
    );
  }
}

@Riverpod(keepAlive: true)
AuthenticationState authState(Ref ref) {
  final authAsync = ref.watch(authViewModelProvider);
  return authAsync.value ?? const AuthenticationState();
}
