import 'package:flutter/foundation.dart';

import '../storage/preferences_storage.dart';

class AppLanguage {
  const AppLanguage._();

  static const _storageKey = 'app.language';
  static const supportedLanguages = ['id', 'en'];

  // Notifier global untuk memantau bahasa yang aktif ('id' atau 'en')
  static final ValueNotifier<String> currentLocale = ValueNotifier<String>(
    'id',
  );

  static PreferencesStorage? _storage;

  // Helper untuk mengecek apakah sedang mode Indonesia
  static bool get isIndonesian => currentLocale.value == 'id';

  /// Memuat bahasa tersimpan (dipanggil sekali saat startup).
  static Future<void> load(PreferencesStorage storage) async {
    _storage = storage;
    try {
      final saved = await storage.getString(_storageKey);
      if (saved != null && supportedLanguages.contains(saved)) {
        currentLocale.value = saved;
      }
    } on Exception {
      // Preferensi gagal dibaca: tetap gunakan bahasa default.
    }
  }

  // Fungsi mengubah bahasa secara realtime di seluruh aplikasi
  static void changeLanguage(String langCode) {
    if (!supportedLanguages.contains(langCode)) return;
    if (currentLocale.value != langCode) {
      currentLocale.value = langCode;
      _storage?.setString(_storageKey, langCode);
    }
  }

  /// Teks dwibahasa sederhana: `AppLanguage.t('Masuk', 'Login')`.
  static String t(String id, String en) => isIndonesian ? id : en;

  // Kamus Kata / Terjemahan
  static final Map<String, Map<String, String>> _localizedValues = {
    'id': {
      'welcome_title': 'Selamat Datang',
      'welcome_subtitle': 'Jelajahi keindahan sejarah dan budaya di Kampoeng Heritage Kayutangan Malang.',
      'login': 'Masuk',
      'register': 'Daftar',
      'email': 'Email',
      'password': 'Kata Sandi',
      'forgot_password': 'Lupa Kata Sandi?',
      'select_language': 'Pilih Bahasa',
      'home': 'Beranda',
      'ticket': 'Tiket',
      'tour_map': 'Peta Wisata',
      'account': 'Akun Anda',
      'ask_ai': 'Rekomendasi AI',
      'you_are_here': 'Anda di sini',
      'search_place_hint': 'Cari lokasi atau tempat...',
      'all': 'Semua',
      'photo_spot': 'Spot Foto',
      'culinary': 'Kuliner',
      'cafe': 'Cafe',
      'souvenir': 'Cinderamata',
      'history': 'Sejarah',
      'toilet': 'Toilet',
      'mosque': 'Masjid',
      'lodging': 'Penginapan',
      'reviews': 'Ulasan',
      'my_tickets': 'Tiket Saya',
      'active_ticket': 'Tiket Aktif',
      'ticket_history': 'Riwayat Tiket',
      'settings': 'Pengaturan',
      'logout': 'Keluar',
      'save_changes': 'Simpan Perubahan',
      'retry': 'Coba Lagi',
      'cancel': 'Batal',
      'close': 'Tutup',
      'see_all': 'Lihat Semua',
      'loading': 'Memuat...',
    },
    'en': {
      'welcome_title': 'Welcome',
      'welcome_subtitle': 'Explore the historical beauty and culture at Kampoeng Heritage Kayutangan Malang.',
      'login': 'Login',
      'register': 'Register',
      'email': 'Email',
      'password': 'Password',
      'forgot_password': 'Forgot Password?',
      'select_language': 'Select Language',
      'home': 'Home',
      'ticket': 'Tickets',
      'tour_map': 'Tour Map',
      'account': 'My Account',
      'ask_ai': 'AI Picks',
      'you_are_here': 'You are here',
      'search_place_hint': 'Search locations or places...',
      'all': 'All',
      'photo_spot': 'Photo Spot',
      'culinary': 'Culinary',
      'cafe': 'Cafe',
      'souvenir': 'Souvenirs',
      'history': 'History',
      'toilet': 'Restroom',
      'mosque': 'Mosque',
      'lodging': 'Lodging',
      'reviews': 'Reviews',
      'my_tickets': 'My Tickets',
      'active_ticket': 'Active Ticket',
      'ticket_history': 'Ticket History',
      'settings': 'Settings',
      'logout': 'Logout',
      'save_changes': 'Save Changes',
      'retry': 'Try Again',
      'cancel': 'Cancel',
      'close': 'Close',
      'see_all': 'See All',
      'loading': 'Loading...',
    },
  };

  // Fungsi praktis memanggil teks: AppLanguage.tr('key')
  static String tr(String key) {
    return _localizedValues[currentLocale.value]?[key] ?? key;
  }
}
