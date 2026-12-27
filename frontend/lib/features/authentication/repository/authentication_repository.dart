import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../common/local/token_storage.dart';
import '../../common/remote/api_client.dart';
import '../../common/remote/auth_interceptor.dart';
import '../model/auth_user.dart';

part 'authentication_repository.g.dart';

@Riverpod(keepAlive: true)
AuthenticationRepository authenticationRepository(Ref ref) {
  return AuthenticationRepository(
    apiClient: ref.watch(apiClientProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
}

class AuthenticationRepository {
  AuthenticationRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage;

  static const _loginPath = '/auth/login';
  static const _registerPath = '/auth/register';
  static const _refreshPath = '/auth/refresh';
  static const _mePath = '/auth/me';
  static const _logoutPath = '/auth/logout';

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  Future<AuthUser> login({
    required String identifier,
    required String password,
  }) async {
    final payload = <String, dynamic>{
      'identifier': identifier.trim(),
      'password': password,
    };

    final response = await _apiClient.post<Map<String, dynamic>>(
      _loginPath,
      data: payload,
      options: Options(extra: const {AuthInterceptor.skipAuthKey: true}),
    );

    final root = _unwrapDataMap(response);
    await _persistTokensFromResponse(root);

    final userJson = root['user'];
    if (userJson is Map<String, dynamic>) {
      return AuthUser.fromApiJson(userJson);
    }

    return getMe();
  }

  Future<AuthUser?> register({
    required String fullName,
    required String password,
    String? phone,
    String? email,
    String? homeWard,
  }) async {
    final trimmedPhone = phone?.trim();
    final trimmedEmail = email?.trim();
    final trimmedWard = homeWard?.trim();

    final payload = <String, dynamic>{
      'fullName': fullName.trim(),
      if (trimmedPhone != null && trimmedPhone.isNotEmpty)
        'phone': trimmedPhone,
      if (trimmedEmail != null && trimmedEmail.isNotEmpty)
        'email': trimmedEmail,
      'password': password,
      if (trimmedWard != null && trimmedWard.isNotEmpty)
        'homeWard': trimmedWard,
    };

    final response = await _apiClient.post<Map<String, dynamic>>(
      _registerPath,
      data: payload,
      options: Options(extra: const {AuthInterceptor.skipAuthKey: true}),
    );

    final root = _unwrapDataMap(response);
    final hasAccessToken = await _persistTokensFromResponse(root);

    final userJson = root['user'];
    if (hasAccessToken && userJson is Map<String, dynamic>) {
      return AuthUser.fromApiJson(userJson);
    }

    if (hasAccessToken) {
      return getMe();
    }

    return null;
  }

  Future<bool> refreshTokens() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    final response = await _apiClient.post<Map<String, dynamic>>(
      _refreshPath,
      data: {'refreshToken': refreshToken},
      options: Options(extra: const {AuthInterceptor.skipAuthKey: true}),
    );

    final root = _unwrapDataMap(response);
    return _persistTokensFromResponse(root);
  }

  Future<AuthUser> getMe() async {
    final response = await _apiClient.get<Map<String, dynamic>>(_mePath);
    final root = _unwrapDataMap(response);
    final userJson = root['user'];
    if (userJson is Map<String, dynamic>) {
      return AuthUser.fromApiJson(userJson);
    }
    return AuthUser.fromApiJson(root);
  }

  Future<void> logout() async {
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _apiClient.post<dynamic>(
          _logoutPath,
          data: {'refreshToken': refreshToken},
        );
      }
    } catch (_) {
      // Clear local session regardless of remote logout response.
    } finally {
      await _tokenStorage.clearTokens();
    }
  }

  Future<void> clearSession() => _tokenStorage.clearTokens();

  Future<bool> hasStoredToken() async {
    final token = await _tokenStorage.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Map<String, dynamic> _unwrapDataMap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return response;
  }

  Future<bool> _persistTokensFromResponse(Map<String, dynamic> root) async {
    final accessToken = root['accessToken'] ?? root['access_token'];
    final refreshToken = root['refreshToken'] ?? root['refresh_token'];

    if (accessToken is String && accessToken.isNotEmpty) {
      await _tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken is String ? refreshToken : null,
      );
      return true;
    }
    return false;
  }
}
