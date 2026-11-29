# Kayutangan Heritage — Mobile (Flutter)

Aplikasi wisata Kampoeng Heritage Kayutangan Malang: katalog tempat, peta wisata,
pembelian tiket (QRIS manual), dan akun pengguna.

## Menjalankan

```bash
cp env/dev.example.json env/dev.json   # isi sesuai kebutuhan, file ini tidak di-commit
flutter pub get
flutter run --dart-define-from-file=env/dev.json
```

| Key | Default | Keterangan |
|---|---|---|
| `API_BASE_URL` | kosong | Contoh emulator Android: `http://10.0.2.2:3000/api`; HP fisik: `http://<IP-LAN-laptop>:3000/api` |
| `USE_MOCK_DATA` | `true` | `false` + `API_BASE_URL` terisi = mode API |
| `API_TIMEOUT_SECONDS` | `15` | Timeout request |
| `ENABLE_PUSH_NOTIFICATION` | `false` | Butuh konfigurasi Firebase |
| `MOCK_ADMIN_EMAIL` | kosong | Mode mock: akun yang didaftarkan dengan email ini menjadi admin (untuk menguji fitur kamera) |

HTTP (cleartext) hanya diizinkan di build **debug**. Build release membutuhkan backend HTTPS.

## Arsitektur (MVVM)

```
lib/
  app.dart / main.dart        Bootstrap, MaterialApp, penanganan notifikasi
  core/
    config/                   AppConfig (dart-define)
    di/                       AppDependencies (composition root) + AppScope
    routing/                  AppRoutes, AppRouter (guard login & admin)
    network/                  ApiClient, interceptor (auth token, logging), endpoint
    storage/                  Secure storage (token/sesi), preferences (bahasa)
    services/                 Lokasi (GPS), kamera, push notification, map provider
    presentation/             BaseViewModel (loading/error/success)
    components/ theme/        Komponen UI & tema bersama
    error/ utils/ localization/
  features/<fitur>/
    domain/                   Entity, kontrak repository, use case
    data/                     Repository mock & API, datasource, model (DTO)
    presentation/             ViewModel, View, komponen
```

Pemilihan mock vs API hanya dilakukan di `core/di/app_dependencies.dart`.

### Lapisan REST API client

Semua komunikasi ke backend utama (Express.js, repository terpisah) melewati:

```
core/network/api_client.dart          Satu-satunya HTTP client (base URL dari env, timeout, mapping error)
core/network/api_endpoints.dart       Daftar endpoint backend
core/network/interceptors/            auth_interceptor (Bearer token + 401), logging_interceptor (debug)
core/storage/token_storage.dart       Token di secure storage
features/<fitur>/data/datasources/*_remote_datasource.dart   Pemanggil endpoint per fitur
features/<fitur>/data/models/         Model API (DTO) <-> entity domain
features/<fitur>/data/repositories/   *_api.dart (REST) & *_mock/_memory.dart (fallback)
```

View dan ViewModel tidak pernah memanggil HTTP secara langsung.

## Konfigurasi eksternal

### Peta (OpenStreetMap — gratis, tanpa API key)
Peta memakai `flutter_map` + `latlong2` dengan tile OpenStreetMap (`lib/core/services/map_tiles.dart`).
Google Maps tidak dipakai. Atribusi "© OpenStreetMap contributors" wajib tetap tampil, dan
user-agent aplikasi dikirim sesuai kebijakan tile OSM. Untuk trafik besar, ganti URL tile
ke penyedia lain / self-hosted. Rute per kategori (titik berurutan) diatur admin lewat
peta di dashboard web dan dimuat dari `GET /rute?dengan_titik=1`.

### Firebase Cloud Messaging
1. Jalankan `flutterfire configure` (membuat `lib/firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist`).
2. Teruskan `DefaultFirebaseOptions.currentPlatform` ke `FirebaseNotificationService(firebaseOptions: ...)` di `AppDependencies.create`.
3. Set `ENABLE_PUSH_NOTIFICATION=true`.
4. iOS: aktifkan capability *Push Notifications* & *Background Modes → Remote notifications*, unggah APNs key ke Firebase.

Tanpa konfigurasi tersebut service otomatis berstatus `notConfigured` dan aplikasi tetap berjalan.

## Pengujian

```bash
dart format lib test
flutter analyze
flutter test
flutter build apk --debug --dart-define-from-file=env/dev.example.json
```

Lihat juga `docs/AUDIT.md` dan `docs/BACKEND_INTEGRATION.md`.
