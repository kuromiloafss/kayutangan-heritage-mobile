/// Sumber data yang dipakai repository.
enum DataSourceMode { mock, api }

/// Konfigurasi aplikasi yang dibaca dari `--dart-define` /
/// `--dart-define-from-file=env/<nama>.json`.
///
/// Tidak ada nilai rahasia yang di-hardcode di sini. Jika sebuah nilai belum
/// diisi, fitur terkait otomatis memakai fallback yang aman (misal: data mock,
/// peta OpenStreetMap, push notification nonaktif).
class AppConfig {
  /// Base URL REST API Express.js, contoh `http://10.0.2.2:3000/api`.
  final String apiBaseUrl;

  /// `true` = repository memakai data mock terstruktur.
  final bool useMockData;

  /// Aktifkan inisialisasi Firebase Cloud Messaging.
  final bool enablePushNotification;

  /// Hanya untuk mode mock: email yang diperlakukan sebagai admin.
  /// Kosong = tidak ada akun admin di mode mock.
  final String mockAdminEmail;

  /// Batas waktu request HTTP.
  final Duration requestTimeout;

  const AppConfig({
    required this.apiBaseUrl,
    required this.useMockData,
    required this.enablePushNotification,
    required this.mockAdminEmail,
    required this.requestTimeout,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
      useMockData: bool.fromEnvironment('USE_MOCK_DATA', defaultValue: true),
      enablePushNotification: bool.fromEnvironment('ENABLE_PUSH_NOTIFICATION'),
      mockAdminEmail: String.fromEnvironment('MOCK_ADMIN_EMAIL'),
      requestTimeout: Duration(
        seconds: int.fromEnvironment('API_TIMEOUT_SECONDS', defaultValue: 15),
      ),
    );
  }

  bool get hasApiBaseUrl => apiBaseUrl.trim().isNotEmpty;

  /// Mode API hanya aktif bila mock dimatikan DAN base URL tersedia.
  DataSourceMode get dataSource =>
      !useMockData && hasApiBaseUrl ? DataSourceMode.api : DataSourceMode.mock;

  bool get isApiMode => dataSource == DataSourceMode.api;

  /// Mengubah path media dari backend (mis. `/uploads/tempat/a.png`) menjadi
  /// URL absolut berdasarkan host [apiBaseUrl]. URL absolut dikembalikan apa
  /// adanya; `null` bila path kosong.
  String? resolveMediaUrl(String? path) {
    final value = path?.trim() ?? '';
    if (value.isEmpty) return null;
    final parsed = Uri.tryParse(value);
    if (parsed != null && parsed.hasScheme) return value;
    if (!hasApiBaseUrl) return null;
    return Uri.parse(apiBaseUrl.trim()).resolve(value).toString();
  }
}
