import 'package:freezed_annotation/freezed_annotation.dart';

import '../../model/auth_user.dart';

part 'authentication_state.freezed.dart';

enum AuthStatus {
  initial,
  authenticated,
  unauthenticated,
}

@freezed
abstract class AuthenticationState with _$AuthenticationState {
  const AuthenticationState._();

  const factory AuthenticationState({
    @Default(AuthStatus.initial) AuthStatus status,
    AuthUser? user,
    String? errorMessage,
  }) = _AuthenticationState;

  bool get isAuthenticated => status == AuthStatus.authenticated && user != null;
}
