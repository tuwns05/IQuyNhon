import 'package:dio/dio.dart';

import '../local/token_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    required TokenStorage tokenStorage,
    Future<void> Function()? onUnauthorized,
  })  : _dio = dio,
        _tokenStorage = tokenStorage,
        _onUnauthorized = onUnauthorized;

  static const String skipAuthKey = 'skipAuth';
  static const String retryAfterRefreshKey = '_retryAfterRefresh';

  final Dio _dio;
  final TokenStorage _tokenStorage;
  final Future<void> Function()? _onUnauthorized;
  bool _isRefreshing = false;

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
    final alreadyRetried = err.requestOptions.extra[retryAfterRefreshKey] == true;

    if (isUnauthorized && !skipAuth && !alreadyRetried && !_isRefreshing) {
      _isRefreshing = true;
      try {
        final newAccessToken = await _tryRefreshToken();
        if (newAccessToken != null) {
          final retryOptions = err.requestOptions;
          retryOptions.extra[retryAfterRefreshKey] = true;
          retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';
          final retryResponse = await _dio.fetch<dynamic>(retryOptions);
          handler.resolve(retryResponse);
          return;
        }
        await _tokenStorage.clearTokens();
        await _onUnauthorized?.call();
      } catch (_) {
        await _tokenStorage.clearTokens();
        await _onUnauthorized?.call();
      } finally {
        _isRefreshing = false;
      }
    }

    handler.next(err);
  }

  Future<String?> _tryRefreshToken() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    final refreshClient = Dio(
      BaseOptions(
        baseUrl: _dio.options.baseUrl,
        connectTimeout: _dio.options.connectTimeout,
        receiveTimeout: _dio.options.receiveTimeout,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    final response = await refreshClient.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );

    final body = response.data;
    if (body == null) return null;
    final data = body['data'];
    final root = data is Map<String, dynamic> ? data : body;

    final nextAccess = root['accessToken'] ?? root['access_token'];
    final nextRefresh = root['refreshToken'] ?? root['refresh_token'];
    if (nextAccess is String && nextAccess.isNotEmpty) {
      await _tokenStorage.saveTokens(
        accessToken: nextAccess,
        refreshToken: nextRefresh is String ? nextRefresh : null,
      );
      return nextAccess;
    }
    return null;
  }
}
