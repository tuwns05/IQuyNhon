import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../utils/utils.dart';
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
    state = const AsyncValue.loading();
    try {
      final user = await ref.read(authenticationRepositoryProvider).login(
            identifier: identifier,
            password: password,
          );
      state = AsyncData(
        AuthenticationState(
          status: AuthStatus.authenticated,
          user: user,
        ),
      );
      return true;
    } catch (error) {
      state = AsyncData(
        AuthenticationState(
          status: AuthStatus.unauthenticated,
          errorMessage: Utils.getErrorMessage(error),
        ),
      );
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String password,
    String? phone,
    String? email,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await ref.read(authenticationRepositoryProvider).register(
            fullName: fullName,
            password: password,
            phone: phone,
            email: email,
          );

      if (user != null) {
        state = AsyncData(
          AuthenticationState(
            status: AuthStatus.authenticated,
            user: user,
          ),
        );
      } else {
        state = const AsyncData(
          AuthenticationState(status: AuthStatus.unauthenticated),
        );
      }
      return true;
    } catch (error) {
      state = AsyncData(
        AuthenticationState(
          status: AuthStatus.unauthenticated,
          errorMessage: Utils.getErrorMessage(error),
        ),
      );
      return false;
    }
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
