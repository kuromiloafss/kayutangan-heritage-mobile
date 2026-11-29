import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/repositories/device_repository.dart';

/// `POST /devices` & `DELETE /devices/:token` (wajib login).
class DeviceRepositoryApi implements DeviceRepository {
  final ApiClient _client;

  const DeviceRepositoryApi(this._client);

  static String get _platform {
    if (kIsWeb) return 'web';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
  }

  @override
  Future<void> register(String deviceToken) async {
    await _client.post(
      ApiEndpoints.devices,
      body: {'token': deviceToken, 'platform': _platform},
    );
  }

  @override
  Future<void> unregister(String deviceToken) async {
    await _client.delete(ApiEndpoints.device(deviceToken));
  }
}

/// Mode mock: tidak ada server untuk didaftarkan.
class DeviceRepositoryNoop implements DeviceRepository {
  const DeviceRepositoryNoop();

  @override
  Future<void> register(String deviceToken) async {}

  @override
  Future<void> unregister(String deviceToken) async {}
}
