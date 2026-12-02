import 'package:phone_numbers_parser/phone_numbers_parser.dart';

/// Jenis pengguna dari kode negara nomor telepon. BUKAN role akses
/// (role tetap admin / pengunjung).
enum JenisPengguna {
  lokal,
  turis;

  /// Nilai `jenis_pengguna` dari backend (`LOKAL` / `TURIS`); lainnya null.
  static JenisPengguna? fromApi(Object? value) {
    switch (value?.toString().trim().toUpperCase()) {
      case 'LOKAL':
        return JenisPengguna.lokal;
      case 'TURIS':
        return JenisPengguna.turis;
    }
    return null;
  }

  String get apiValue => this == lokal ? 'LOKAL' : 'TURIS';

  /// Kategori harga tiket yang dipakai backend.
  String get kategoriTiket => this == lokal ? 'Lokal' : 'Turis';
}

/// Hasil analisis nomor: valid (dengan nomor E.164 & jenis) atau pesan error.
class HasilNomorTelepon {
  final String? nomor;
  final String? kodeNegara;

  /// Kode ISO negara nomor (mis. `ID`), bila valid.
  final String? iso;
  final JenisPengguna? jenis;
  final String? pesan;

  const HasilNomorTelepon._({this.nomor, this.kodeNegara, this.iso, this.jenis, this.pesan});

  bool get ok => nomor != null;
}

/// Aturan yang SAMA dengan backend (`backend-utama/utils/telepon.js`):
/// - wajib diawali "+" (atau "00") + kode negara; spasi, "-", ".", "(", ")"
///   dibuang;
/// - divalidasi dengan metadata libphonenumber;
/// - +62 -> LOKAL, kode negara valid lain -> TURIS, tidak valid -> ditolak.
///
/// Di aplikasi ini hanya untuk UX (pratinjau & validasi form). Klasifikasi
/// yang berlaku tetap dihitung & disimpan backend.
class PhoneClassifier {
  const PhoneClassifier._();

  static const kodeLokal = '62';

  static String bersihkan(String raw) {
    var v = raw.trim().replaceAll(RegExp(r'[\s\-.()]'), '');
    if (v.startsWith('00')) v = '+${v.substring(2)}';
    return v;
  }

  static HasilNomorTelepon analisis(String raw) {
    final v = bersihkan(raw);
    if (v.isEmpty) return const HasilNomorTelepon._(pesan: 'kosong');
    if (!v.startsWith('+')) {
      return const HasilNomorTelepon._(pesan: 'tanpa_kode');
    }
    if (!RegExp(r'^\+[0-9]+$').hasMatch(v)) {
      return const HasilNomorTelepon._(pesan: 'karakter');
    }
    if (v.length > 16) return const HasilNomorTelepon._(pesan: 'panjang');
    final PhoneNumber parsed;
    try {
      parsed = PhoneNumber.parse(v);
    } catch (_) {
      return const HasilNomorTelepon._(pesan: 'kode_tidak_dikenal');
    }
    if (!parsed.isValid()) {
      return HasilNomorTelepon._(
        kodeNegara: parsed.countryCode,
        pesan: 'tidak_valid',
      );
    }
    final kode = parsed.countryCode;
    return HasilNomorTelepon._(
      nomor: parsed.international,
      kodeNegara: kode,
      iso: parsed.isoCode.name,
      jenis: kode == kodeLokal ? JenisPengguna.lokal : JenisPengguna.turis,
    );
  }
}
