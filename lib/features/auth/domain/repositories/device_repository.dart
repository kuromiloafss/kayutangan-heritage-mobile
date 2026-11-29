/// Pendaftaran perangkat untuk push notification (FCM) di backend.
abstract class DeviceRepository {
  Future<void> register(String deviceToken);

  Future<void> unregister(String deviceToken);
}
