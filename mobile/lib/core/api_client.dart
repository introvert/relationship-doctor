import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'config.dart';
import 'token_store.dart';

/// Thin wrapper around [Dio] that:
///  * attaches `Authorization: Bearer <access_token>` on every request,
///  * transparently refreshes the access token once on a 401,
///  * unwraps the standard `{data, error, meta}` response envelope, and
///  * throws a typed [ApiException] on API or transport errors.
class ApiClient {
  ApiClient({required TokenStore tokenStore, Dio? dio})
      : _tokenStore = tokenStore,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout: AppConfig.connectTimeout,
                receiveTimeout: AppConfig.receiveTimeout,
                contentType: Headers.jsonContentType,
                // We validate status ourselves so the envelope error can be read.
                validateStatus: (_) => true,
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final skipAuth = options.extra['skipAuth'] == true;
          if (!skipAuth && options.headers['Authorization'] == null) {
            final token = await _tokenStore.readAccessToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;
  final TokenStore _tokenStore;

  Dio get raw => _dio;

  // ---------------------------------------------------------------------------
  // Public verbs. Each returns the unwrapped `data` payload.
  // ---------------------------------------------------------------------------

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: query), path: path);

  Future<dynamic> post(String path, {Object? body}) =>
      _send(() => _dio.post(path, data: body), path: path);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send(() => _dio.patch(path, data: body), path: path);

  Future<dynamic> delete(String path, {Object? body}) =>
      _send(() => _dio.delete(path, data: body), path: path);

  Future<dynamic> postMultipart(String path, FormData formData) => _send(
        // dio derives the multipart content-type (with boundary) from FormData.
        () => _dio.post(path, data: formData),
        path: path,
      );

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  Future<dynamic> _send(
    Future<Response<dynamic>> Function() request, {
    required String path,
  }) async {
    Response<dynamic> response;
    try {
      response = await request();
    } on DioException catch (e) {
      throw ApiException(
        message: _transportMessage(e),
        code: 'network_error',
        statusCode: e.response?.statusCode,
      );
    }

    // Attempt a single token refresh + retry on 401.
    if (response.statusCode == 401) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        try {
          response = await request();
        } on DioException catch (e) {
          throw ApiException(
            message: _transportMessage(e),
            code: 'network_error',
            statusCode: e.response?.statusCode,
          );
        }
      }
    }

    return _unwrap(response);
  }

  dynamic _unwrap(Response<dynamic> response) {
    final status = response.statusCode ?? 0;
    final body = response.data;

    if (body is Map) {
      final error = body['error'];
      if (error is Map) {
        throw ApiException(
          message: (error['message'] as String?) ?? 'Something went wrong.',
          code: error['code'] as String?,
          statusCode: status,
          details: error['details'],
        );
      }
      if (status >= 200 && status < 300) {
        // Present, unwrap `data` (may itself be null).
        return body['data'];
      }
    }

    // Non-envelope error responses.
    if (status < 200 || status >= 300) {
      throw ApiException(
        message: 'Request failed (HTTP $status).',
        statusCode: status,
      );
    }
    return body;
  }

  bool _refreshing = false;

  Future<bool> _tryRefresh() async {
    if (_refreshing) return false;
    _refreshing = true;
    try {
      final refreshToken = await _tokenStore.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final res = await _dio.post(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
        // Do not attach the (expired) access token to the refresh call.
        options: Options(extra: {'skipAuth': true}),
      );
      final body = res.data;
      if (res.statusCode == 200 &&
          body is Map &&
          body['error'] == null &&
          body['data'] is Map) {
        final newAccess = (body['data'] as Map)['access_token'] as String?;
        if (newAccess != null && newAccess.isNotEmpty) {
          await _tokenStore.saveAccessToken(newAccess);
          return true;
        }
      }
      return false;
    } on DioException {
      return false;
    } finally {
      _refreshing = false;
    }
  }

  String _transportMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The connection timed out. Check your network and try again.';
      case DioExceptionType.connectionError:
        return 'Could not reach Mend. Is the server running?';
      default:
        return e.message ?? 'A network error occurred.';
    }
  }
}
