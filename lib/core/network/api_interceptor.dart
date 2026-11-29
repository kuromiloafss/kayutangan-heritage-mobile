import 'dart:async';

import '../error/app_exception.dart';

/// Representasi request yang dapat dimodifikasi interceptor sebelum dikirim.
class ApiRequest {
  final String method;
  final Uri uri;
  final Map<String, String> headers;
  final Object? body;

  ApiRequest({
    required this.method,
    required this.uri,
    required this.headers,
    this.body,
  });
}

/// Representasi respons mentah yang diterima dari server.
class ApiRawResponse {
  final int statusCode;
  final String body;

  const ApiRawResponse({required this.statusCode, required this.body});
}

/// Kontrak interceptor (pola mirip Dio, tanpa menambah dependency).
abstract class ApiInterceptor {
  const ApiInterceptor();

  FutureOr<void> onRequest(ApiRequest request) {}

  FutureOr<void> onResponse(ApiRequest request, ApiRawResponse response) {}

  FutureOr<void> onError(ApiRequest request, AppException error) {}
}
