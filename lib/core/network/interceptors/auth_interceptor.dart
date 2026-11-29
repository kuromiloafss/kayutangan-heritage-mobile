import 'dart:async';

import '../../error/app_exception.dart';
import '../../storage/token_storage.dart';
import '../api_interceptor.dart';

/// Menambahkan header `Authorization: Bearer <token>` bila token tersedia,
/// dan memanggil [onUnauthorized] saat server membalas 401.
class AuthInterceptor extends ApiInterceptor {
  final TokenStorage tokenStorage;
  final FutureOr<void> Function()? onUnauthorized;

  const AuthInterceptor({required this.tokenStorage, this.onUnauthorized});

  @override
  Future<void> onRequest(ApiRequest request) async {
    final token = await tokenStorage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
  }

  @override
  Future<void> onError(ApiRequest request, AppException error) async {
    if (error is UnauthorizedException) {
      await onUnauthorized?.call();
    }
  }
}
