import 'dart:async';

import 'package:http/http.dart' as http;

import 'package:kayutangan_heritage/core/config/app_config.dart';
import 'package:kayutangan_heritage/core/di/app_dependencies.dart';
import 'package:kayutangan_heritage/core/services/camera_service.dart';
import 'package:kayutangan_heritage/core/services/external_link_service.dart';
import 'package:kayutangan_heritage/core/services/location_service.dart';
import 'package:kayutangan_heritage/core/services/notification_service.dart';
import 'package:kayutangan_heritage/core/storage/preferences_storage.dart';
import 'package:kayutangan_heritage/core/storage/secure_storage.dart';

const testConfig = AppConfig(
  apiBaseUrl: '',
  useMockData: true,
  enablePushNotification: false,
  mockAdminEmail: 'admin@kayutangan.test',
  requestTimeout: Duration(seconds: 5),
);

class FakeLocationService implements LocationService {
  LocationAccess access;
  Coordinates position;
  final StreamController<Coordinates> controller =
      StreamController<Coordinates>.broadcast();
  int currentPositionCalls = 0;

  FakeLocationService({
    this.access = LocationAccess.granted,
    this.position = (latitude: -7.9780, longitude: 112.6300),
  });

  @override
  Future<LocationAccess> ensureAccess() async => access;

  @override
  Future<Coordinates> getCurrentPosition() async {
    currentPositionCalls++;
    return position;
  }

  @override
  Stream<Coordinates> watchPosition() => controller.stream;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class FakeCameraService implements CameraService {
  CameraResult nextResult;
  int captureCalls = 0;

  FakeCameraService({CameraResult? result})
    : nextResult =
          result ??
          CameraResult.success(
            CapturedPhoto(
              path: '/tmp/photo.jpg',
              sizeBytes: 200 * 1024,
              capturedAt: DateTime(2026, 11, 27, 10),
            ),
          );

  @override
  Future<CameraResult> capturePhoto() async {
    captureCalls++;
    return nextResult;
  }

  @override
  Future<bool> openAppSettings() async => true;
}

AppDependencies createTestDependencies({
  AppConfig config = testConfig,
  LocationService? locationService,
  CameraService? cameraService,
}) {
  return AppDependencies.create(
    config: config,
    secureStorage: InMemorySecureStorage(),
    preferences: InMemoryPreferencesStorage(),
    locationService: locationService ?? FakeLocationService(),
    cameraService: cameraService ?? FakeCameraService(),
    notificationService: const DisabledNotificationService(),
  );
}

/// Pembuka URL palsu: mencatat URL halaman pembayaran yang dibuka.
class FakeLinkService implements ExternalLinkService {
  final List<String> opened = [];
  bool result = true;

  @override
  Future<bool> open(String url) async {
    opened.add(url);
    return result;
  }
}

const apiTestConfig = AppConfig(
  apiBaseUrl: 'http://test.local/api',
  useMockData: false,
  enablePushNotification: false,
  mockAdminEmail: '',
  requestTimeout: Duration(seconds: 5),
);

/// Dependencies mode API dengan HTTP palsu (mis. FakeTicketBackend.client).
AppDependencies createApiTestDependencies({required http.Client httpClient, ExternalLinkService? links}) {
  return AppDependencies.create(
    config: apiTestConfig,
    secureStorage: InMemorySecureStorage(),
    preferences: InMemoryPreferencesStorage(),
    locationService: FakeLocationService(),
    cameraService: FakeCameraService(),
    notificationService: const DisabledNotificationService(),
    externalLinkService: links ?? FakeLinkService(),
    httpClient: httpClient,
  );
}
