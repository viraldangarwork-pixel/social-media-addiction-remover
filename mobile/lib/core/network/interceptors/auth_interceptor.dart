import 'package:dio/dio.dart';
import '../../config/app_constants.dart';
import '../../storage/secure_storage.dart';

/// Injects Bearer token into every request.
/// On 401 response: attempts token refresh, retries once.
/// On second 401: clears tokens and emits unauthenticated state.
class AuthInterceptor extends Interceptor {
  final SecureStorage _secureStorage;
  final Dio _dio;
  bool _isRefreshing = false;

  AuthInterceptor(this._secureStorage, this._dio);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip auth header for auth endpoints
    if (_isAuthEndpoint(options.path)) {
      return handler.next(options);
    }

    final token = await _secureStorage.read(AppConstants.keyAccessToken);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    return handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401 && !_isRefreshing) {
      _isRefreshing = true;

      try {
        final refreshed = await _refreshToken();
        if (refreshed) {
          // Retry the original request with new token
          final token = await _secureStorage.read(AppConstants.keyAccessToken);
          final opts = err.requestOptions;
          opts.headers['Authorization'] = 'Bearer $token';

          final response = await _dio.fetch(opts);
          _isRefreshing = false;
          return handler.resolve(response);
        }
      } catch (e) {
        // Refresh failed — force logout
        await _secureStorage.deleteAll();
        _isRefreshing = false;
      }
    }

    _isRefreshing = false;
    return handler.next(err);
  }

  Future<bool> _refreshToken() async {
    final refreshToken = await _secureStorage.read(AppConstants.keyRefreshToken);
    if (refreshToken == null) return false;

    try {
      final response = await _dio.post(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
        options: Options(headers: {'Authorization': null}), // No auth header
      );

      final newAccessToken = response.data['access_token'] as String?;
      final newRefreshToken = response.data['refresh_token'] as String?;

      if (newAccessToken == null) return false;

      await _secureStorage.write(AppConstants.keyAccessToken, newAccessToken);
      if (newRefreshToken != null) {
        await _secureStorage.write(AppConstants.keyRefreshToken, newRefreshToken);
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  bool _isAuthEndpoint(String path) {
    return path.contains('/auth/login') ||
        path.contains('/auth/register') ||
        path.contains('/auth/refresh') ||
        path.contains('/config');
  }
}
