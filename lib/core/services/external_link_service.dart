import 'package:url_launcher/url_launcher.dart';

/// Membuka URL di luar aplikasi (halaman pembayaran payment gateway yang resmi).
abstract class ExternalLinkService {
  /// true bila URL berhasil dibuka.
  Future<bool> open(String url);
}

class UrlLauncherLinkService implements ExternalLinkService {
  const UrlLauncherLinkService();

  @override
  Future<bool> open(String url) async {
    final uri = Uri.tryParse(url);
    // Hanya HTTPS (halaman pembayaran hosted payment gateway).
    if (uri == null || uri.scheme != 'https') return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
