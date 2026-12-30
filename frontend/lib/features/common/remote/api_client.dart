import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../constants/app_strings.dart';
import '../../../constants/constants.dart';
import '../../../environment/env.dart';
import '../../authentication/ui/view_model/authentication_view_model.dart';
import '../local/token_storage.dart';
import 'auth_interceptor.dart';

part 'api_client.g.dart';

/// Maps localhost to 10.0.2.2 when running in Android emulator so local NestJS
/// dev server works across Web, Windows, iOS simulator, and Android emulator.
String resolveApiBaseUrl(String rawUrl) {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final uri = Uri.tryParse(rawUrl);
    if (uri != null && (uri.host == 'localhost' || uri.host == '127.0.0.1')) {
      return uri.replace(host: '10.0.2.2').toString();
    }
  }
  return rawUrl;
}

@Riverpod(keepAlive: true)
ApiClient apiClient(Ref ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  return ApiClient(
    baseUrl: resolveApiBaseUrl(Env.apiBaseUrl),
    tokenStorage: tokenStorage,
    onUnauthorized: () async {
      await ref.read(authViewModelProvider.notifier).forceLogout();
    },
  );
}

class ApiClient {
  static const int _timeoutMs = 30000;

  late final Dio _dio;

  ApiClient({
    required String baseUrl,
    required TokenStorage tokenStorage,
    Future<void> Function()? onUnauthorized,
  }) {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(milliseconds: _timeoutMs),
        receiveTimeout: const Duration(milliseconds: _timeoutMs),
        sendTimeout: const Duration(milliseconds: _timeoutMs),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.addAll([
      AuthInterceptor(
        dio: _dio,
        tokenStorage: tokenStorage,
        onUnauthorized: onUnauthorized,
      ),
      if (kDebugMode) _LoggingInterceptor(),
    ]);
  }

  Dio get dio => _dio;

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return response.data as T;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<T> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response.data as T;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<T> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response.data as T;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<T> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response.data as T;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<T> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response.data as T;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutException();
      case DioExceptionType.badResponse:
        return _handleResponseError(error.response);
      case DioExceptionType.cancel:
        return RequestCancelledException();
      case DioExceptionType.connectionError:
        return NoInternetException();
      default:
        return UnknownException();
    }
  }

  Exception _handleResponseError(Response<dynamic>? response) {
    if (response == null) return UnknownException();

    final serverMessage = _extractMessage(response.data);
    switch (response.statusCode) {
      case 400:
      case 422:
        return BadRequestException(
          serverMessage ?? AppStrings.invalidRequestError,
        );
      case 401:
        return UnauthorizedException(
          serverMessage ?? AppStrings.unauthorizedError,
        );
      case 403:
        return ForbiddenException(serverMessage ?? AppStrings.forbiddenError);
      case 404:
        return NotFoundException(serverMessage ?? AppStrings.notFoundError);
      case 409:
        return ConflictException(serverMessage ?? AppStrings.conflictError);
      case 500:
      case 502:
      case 503:
        return ServerException(serverMessage ?? AppStrings.serverError);
      default:
        return UnknownException(serverMessage ?? AppStrings.unknownError);
    }
  }

  String? _extractMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      final errors = data['errors'];
      if (errors is List && errors.isNotEmpty) {
        return errors.map((e) => e.toString()).join(', ');
      }
      final message = data['message'] ?? data['detail'] ?? data['error'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
      if (message is List && message.isNotEmpty) {
        return message.join(', ');
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    return null;
  }
}

class _LoggingInterceptor extends Interceptor {
  Map<String, dynamic> _sanitizeHeaders(Map<String, dynamic> headers) {
    final sanitized = Map<String, dynamic>.from(headers);
    if (sanitized.containsKey('Authorization')) {
      sanitized['Authorization'] = 'Bearer ***';
    }
    return sanitized;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint(
      '${Constants.tag} REQUEST[${options.method}] => ${options.uri}',
    );
    debugPrint('${Constants.tag} Headers: ${_sanitizeHeaders(options.headers)}');
    if (options.data != null) {
      debugPrint('${Constants.tag} Data: ${options.data}');
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    debugPrint(
      '${Constants.tag} RESPONSE[${response.statusCode}] => ${response.requestOptions.path}',
    );
    debugPrint('${Constants.tag} Data: ${response.data}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '${Constants.tag} ERROR[${err.response?.statusCode}] => ${err.requestOptions.path}',
    );
    debugPrint('${Constants.tag} Message: ${err.message}');
    handler.next(err);
  }
}

class TimeoutException implements Exception {
  TimeoutException([this.message = AppStrings.timeoutError]);
  final String message;

  @override
  String toString() => message;
}

class NoInternetException implements Exception {
  NoInternetException([this.message = AppStrings.noInternetError]);
  final String message;

  @override
  String toString() => message;
}

class RequestCancelledException implements Exception {
  RequestCancelledException([this.message = AppStrings.requestCancelledError]);
  final String message;

  @override
  String toString() => message;
}

class BadRequestException implements Exception {
  BadRequestException(this.message);
  final String message;

  @override
  String toString() => message;
}

class UnauthorizedException implements Exception {
  UnauthorizedException([this.message = AppStrings.unauthorizedError]);
  final String message;

  @override
  String toString() => message;
}

class ForbiddenException implements Exception {
  ForbiddenException([this.message = AppStrings.forbiddenError]);
  final String message;

  @override
  String toString() => message;
}

class NotFoundException implements Exception {
  NotFoundException([this.message = AppStrings.notFoundError]);
  final String message;

  @override
  String toString() => message;
}

class ConflictException implements Exception {
  ConflictException([this.message = AppStrings.conflictError]);
  final String message;

  @override
  String toString() => message;
}

class ServerException implements Exception {
  ServerException([this.message = AppStrings.serverError]);
  final String message;

  @override
  String toString() => message;
}

class UnknownException implements Exception {
  UnknownException([this.message = AppStrings.unknownError]);
  final String message;

  @override
  String toString() => message;
}
