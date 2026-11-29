/// Ikon kategori tempat wisata = emoji yang dipilih admin di Web Admin dan
/// disimpan di `kategori_tempat.icon_kategori` (Backend Utama). Emoji HANYA
/// dipakai untuk kategori tempat; bagian lain aplikasi memakai ikon biasa.
///
/// Daftar pilihan sama dengan Web Admin (`frontend-web/src/lib/kategoriIcons.ts`).
class KategoriIcon {
  const KategoriIcon._();

  static const fallback = '📍';

  /// (emoji, kata kunci nama kategori untuk fallback)
  static const pilihan = <(String, List<String>)>[
    ('🍽️', ['kuliner', 'restoran', 'rumah makan', 'makan', 'food']),
    ('☕', ['kafe', 'cafe', 'kopi', 'coffee']),
    ('🚻', ['toilet', 'wc', 'kamar mandi']),
    ('🕌', ['masjid', 'musholla', 'mushola', 'ibadah', 'gereja', 'klenteng']),
    ('🅿️', ['parkir', 'parking']),
    ('🏛️', ['sejarah', 'heritage', 'bersejarah', 'cagar']),
    ('🖼️', ['museum', 'galeri']),
    ('🌳', ['taman', 'park', 'hutan']),
    ('📷', ['foto', 'photo', 'spot']),
    ('🛍️', ['belanja', 'toko', 'pasar', 'shop', 'oleh']),
    ('🎁', ['cinderamata', 'souvenir', 'kerajinan']),
    ('🏨', ['penginapan', 'hotel', 'homestay', 'hostel']),
    ('🚌', ['transportasi', 'halte', 'stasiun', 'terminal', 'bus', 'angkot']),
    ('ℹ️', ['informasi', 'info', 'pusat informasi']),
    ('🏥', ['kesehatan', 'p3k', 'klinik', 'apotek', 'rumah sakit']),
    ('🏢', ['fasilitas', 'umum', 'kantor']),
    ('📍', ['lainnya', 'lain']),
  ];

  /// Nilai teks/nama ikon lama (mis. "fa-utensils", "icon_cafe") — bukan emoji.
  static final _teks = RegExp(r'[A-Za-z0-9_\-]');

  /// Emoji dari backend (pilihan admin) SELALU diutamakan. Fallback sesuai
  /// nama kategori hanya bila kosong / berupa teks lama yang tidak dikenali.
  static String resolve(String? raw, {String? namaKategori}) {
    final value = raw?.trim() ?? '';
    if (value.isNotEmpty && value.runes.length <= 12 && !_teks.hasMatch(value)) return berwarna(value);
    return dariNama(namaKategori);
  }

  /// Paksa tampilan emoji berwarna: simbol satu-codepoint yang default-nya
  /// tampil sebagai teks hitam (mis. ☕ U+2615, 🅿 U+1F17F, ℹ U+2139) diberi
  /// variation selector U+FE0F. Data di database tidak diubah.
  static String berwarna(String emoji) {
    final runes = emoji.runes.toList();
    if (runes.length != 1) return emoji;
    final c = runes.first;
    final perluVs16 = c < 0x1F000 || (c >= 0x1F170 && c <= 0x1F251);
    return perluVs16 ? '$emoji\u{FE0F}' : emoji;
  }

  static String dariNama(String? nama) {
    final n = (nama ?? '').toLowerCase();
    if (n.isEmpty) return fallback;
    for (final (emoji, kunci) in pilihan) {
      if (kunci.any(n.contains)) return emoji;
    }
    return fallback;
  }
}
