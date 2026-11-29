import '../../error/app_exception.dart';
import '../../utils/app_logger.dart';
import '../api_interceptor.dart';

/// Log ringkas khusus debug: method, path, status. Header & body TIDAK dicetak
/// agar token / password tidak bocor ke log.
class LoggingInterceptor extends ApiInterceptor {
  const LoggingInterceptor();

  @override
  void onRequest(ApiRequest request) {
    AppLogger.debug('HTTP ${request.method} ${request.uri.path}');
  }

  @override
  void onResponse(ApiRequest request, ApiRawResponse response) {
    AppLogger.debug(
      'HTTP ${request.method} ${request.uri.path} -> ${response.statusCode}',
    );
  }

  @override
  void onError(ApiRequest request, AppException error) {
    AppLogger.warning(
      'HTTP ${request.method} ${request.uri.path} failed: ${error.runtimeType}',
    );
  }
}
