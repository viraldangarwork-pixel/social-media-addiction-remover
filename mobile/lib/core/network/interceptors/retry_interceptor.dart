import 'package:dio/dio.dart';

/// Retries failed requests (network errors) with exponential backoff.
/// Does NOT retry 4xx/5xx HTTP errors (those are intentional server responses).
class RetryInterceptor extends Interceptor {
  final Dio _dio;
  static const int _maxRetries = 3;

  RetryInterceptor(this._dio);

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // Only retry on connection/timeout errors, not HTTP errors
    if (!_shouldRetry(err)) {
      return handler.next(err);
    }

    final retryCount = err.requestOptions.extra['retryCount'] as int? ?? 0;

    if (retryCount >= _maxRetries) {
      return handler.next(err);
    }

    // Exponential backoff: 1s, 2s, 4s
    final delay = Duration(seconds: 1 << retryCount);
    await Future.delayed(delay);

    // Increment retry counter
    err.requestOptions.extra['retryCount'] = retryCount + 1;

    try {
      final response = await _dio.fetch(err.requestOptions);
      return handler.resolve(response);
    } on DioException catch (e) {
      return handler.next(e);
    }
  }

  bool _shouldRetry(DioException err) {
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.connectionError;
  }
}
