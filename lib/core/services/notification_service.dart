import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../utils/app_logger.dart';
import 'notification_payload.dart';

/// Handler pesan saat aplikasi di background / terminated.
/// Wajib fungsi top-level + `vm:entry-point`.
///
/// Notifikasi dengan blok `notification` ditampilkan otomatis oleh sistem;
/// di sini tidak ada akses UI. Aksi saat pengguna menekan notifikasi
/// ditangani lewat `onMessageOpenedApp` / `getInitialMessage`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } on Exception {
    // Firebase belum dikonfigurasi: abaikan.
  }
}

enum NotificationServiceStatus {
  /// `ENABLE_PUSH_NOTIFICATION` tidak aktif.
  disabled,

  /// Konfigurasi Firebase (google-services.json / firebase_options.dart)
  /// belum tersedia.
  notConfigured,

  /// Firebase siap, menunggu izin notifikasi dari pengguna.
  awaitingPermission,

  permissionDenied,
  ready,
}

/// Abstraksi push notification agar View/ViewModel tidak bergantung
/// langsung pada Firebase.
abstract class NotificationService {
  NotificationServiceStatus get status;

  /// Pesan yang diterima saat aplikasi terbuka (foreground).
  Stream<NotificationPayload> get onForegroundMessage;

  /// Notifikasi yang ditekan pengguna (dari background maupun terminated).
  Stream<NotificationPayload> get onNotificationOpened;

  /// Inisialisasi Firebase & listener. Tidak menampilkan dialog apa pun,
  /// aman dipanggil sebelum `runApp`.
  Future<void> initialize();

  /// Meminta izin notifikasi & mendaftarkan perangkat ke FCM. Dipanggil
  /// pada momen yang relevan (setelah pengguna masuk ke beranda).
  Future<void> requestPermission();

  /// ID registrasi FCM perangkat terakhir. Dikirim ke backend
  /// (`POST /devices`) agar server dapat mengirim notifikasi ke perangkat ini.
  String? get deviceRegistrationId;

  /// Memancarkan ID registrasi FCM setiap kali didapat / diperbarui.
  Stream<String> get onDeviceRegistered;

  Future<void> dispose();
}

class FirebaseNotificationService implements NotificationService {
  final bool enabled;
  final FirebaseOptions? firebaseOptions;

  final _foreground = StreamController<NotificationPayload>.broadcast();
  final _opened = StreamController<NotificationPayload>.broadcast();
  final _registered = StreamController<String>.broadcast();
  final List<StreamSubscription<RemoteMessage>> _subscriptions = [];
  final List<StreamSubscription<String>> _registrationSubscriptions = [];
  NotificationPayload? _pendingInitialMessage;
  String? _deviceRegistrationId;

  NotificationServiceStatus _status = NotificationServiceStatus.disabled;

  /// [firebaseOptions] diisi dari `firebase_options.dart` hasil
  /// `flutterfire configure`. Bila null, Firebase membaca
  /// `google-services.json` / `GoogleService-Info.plist`.
  FirebaseNotificationService({required this.enabled, this.firebaseOptions});

  @override
  NotificationServiceStatus get status => _status;

  @override
  String? get deviceRegistrationId => _deviceRegistrationId;

  @override
  Stream<String> get onDeviceRegistered => _registered.stream;

  @override
  Stream<NotificationPayload> get onForegroundMessage => _foreground.stream;

  @override
  Stream<NotificationPayload> get onNotificationOpened {
    // Pesan pembuka aplikasi dari kondisi terminated dikirim setelah ada
    // listener (router) agar tidak hilang.
    final pending = _pendingInitialMessage;
    if (pending != null) {
      _pendingInitialMessage = null;
      scheduleMicrotask(() => _opened.add(pending));
    }
    return _opened.stream;
  }

  @override
  Future<void> initialize() async {
    if (!enabled) {
      _status = NotificationServiceStatus.disabled;
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: firebaseOptions);
      }
    } on Exception catch (error) {
      _status = NotificationServiceStatus.notConfigured;
      AppLogger.warning(
        'Push notification nonaktif: Firebase belum dikonfigurasi (${error.runtimeType}).',
      );
      return;
    }

    final messaging = FirebaseMessaging.instance;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    _subscriptions
      ..add(
        FirebaseMessaging.onMessage.listen(
          (message) => _foreground.add(_toPayload(message)),
        ),
      )
      ..add(
        FirebaseMessaging.onMessageOpenedApp.listen(
          (message) => _opened.add(_toPayload(message)),
        ),
      );

    _registrationSubscriptions.add(
      messaging.onRegistered.listen((id) {
        // ID tidak dicetak ke log; diteruskan ke pendaftaran perangkat.
        _deviceRegistrationId = id;
        _registered.add(id);
      }),
    );

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      _pendingInitialMessage = _toPayload(initialMessage);
    }

    _status = NotificationServiceStatus.awaitingPermission;
  }

  @override
  Future<void> requestPermission() async {
    if (_status != NotificationServiceStatus.awaitingPermission) return;
    final messaging = FirebaseMessaging.instance;
    try {
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        _status = NotificationServiceStatus.permissionDenied;
        return;
      }
      // iOS: tampilkan notifikasi juga saat foreground.
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      await messaging.register();
      _status = NotificationServiceStatus.ready;
    } on Exception catch (error) {
      AppLogger.error('Registrasi FCM gagal', error);
    }
  }

  NotificationPayload _toPayload(RemoteMessage message) {
    return NotificationPayload.fromMessage(
      data: message.data,
      title: message.notification?.title,
      body: message.notification?.body,
    );
  }

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    for (final subscription in _registrationSubscriptions) {
      await subscription.cancel();
    }
    await _foreground.close();
    await _opened.close();
    await _registered.close();
  }
}

/// Implementasi kosong untuk test / bila push dimatikan.
class DisabledNotificationService implements NotificationService {
  const DisabledNotificationService();

  @override
  NotificationServiceStatus get status => NotificationServiceStatus.disabled;

  @override
  Stream<NotificationPayload> get onForegroundMessage => const Stream.empty();

  @override
  Stream<NotificationPayload> get onNotificationOpened => const Stream.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> requestPermission() async {}

  @override
  String? get deviceRegistrationId => null;

  @override
  Stream<String> get onDeviceRegistered => const Stream.empty();

  @override
  Future<void> dispose() async {}
}
