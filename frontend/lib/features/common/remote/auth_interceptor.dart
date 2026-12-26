import 'package:dio/dio.dart';

import '../local/token_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStorage tokenStorage,
    Future<void> Function()? onUnauthorized,
  })  : _tokenStorage = tokenStorage,
        _onUnauthorized = onUnauthorized;

  static const String skipAuthKey = 'skipAuth';

  final TokenStorage _tokenStorage;
  final Future<void> Function()? _onUnauthorized;
  bool _isHandlingUnauthorized = false;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final skipAuth = options.extra[skipAuthKey] == true;
    if (!skipAuth) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isUnauthorized = err.response?.statusCode == 401;
    final skipAuth = err.requestOptions.extra[skipAuthKey] == true;

    if (isUnauthorized && !skipAuth && !_isHandlingUnauthorized) {
      _isHandlingUnauthorized = true;
      try {
        // TODO: Refresh access token via POST /auth/refresh and retry err.requestOptions
        // once backend refresh-token endpoint is finalized.
        await _tokenStorage.clearTokens();
        await _onUnauthorized?.call();
      } finally {
        _isHandlingUnauthorized = false;
      }
    }

    handler.next(err);
  }
}
