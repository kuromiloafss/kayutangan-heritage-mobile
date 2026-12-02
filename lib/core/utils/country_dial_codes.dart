import 'phone_classifier.dart';

part 'country_dial_codes.g.dart';

/// Negara + kode telepon internasional untuk pemilih kode negara.
class CountryDialCode {
  /// Kode ISO 3166-1 alpha-2 (mis. `ID`), dipakai untuk bendera.
  final String iso;

  /// Kode telepon tanpa "+" (mis. `62`).
  final String dialCode;
  final String nameId;
  final String nameEn;

  const CountryDialCode({
    required this.iso,
    required this.dialCode,
    required this.nameId,
    required this.nameEn,
  });

  String get dialLabel => '+$dialCode';

  @override
  bool operator ==(Object other) => other is CountryDialCode && other.iso == iso;

  @override
  int get hashCode => iso.hashCode;
}

/// Hasil penggabungan kode negara + nomor lokal.
class NomorInternasional {
  /// Nomor E.164 (mis. `+6281234567890`), null bila tidak valid.
  final String? e164;
  final HasilNomorTelepon hasil;

  const NomorInternasional(this.e164, this.hasil);

  bool get ok => e164 != null;
}

class CountryDialCodes {
  const CountryDialCodes._();

  static const indonesia = CountryDialCode(
    iso: 'ID',
    dialCode: '62',
    nameId: 'Indonesia',
    nameEn: 'Indonesia',
  );

  /// Negara yang sering dipakai pengunjung, tampil paling atas.
  static const _populer = ['ID', 'MY', 'SG', 'AU', 'US', 'GB', 'JP', 'CN', 'KR', 'NL', 'DE', 'FR', 'IN', 'TH', 'PH'];

  /// Semua negara: populer dulu, lalu urut abjad (nama Indonesia).
  static final List<CountryDialCode> semua = [
    for (final iso in _populer) _semuaNegara.firstWhere((c) => c.iso == iso),
    ..._semuaNegara.where((c) => !_populer.contains(c.iso)),
  ];

  static CountryDialCode? byIso(String iso) {
    final kode = iso.toUpperCase();
    for (final c in _semuaNegara) {
      if (c.iso == kode) return c;
    }
    return null;
  }

  /// Negara untuk kode telepon. Kode yang dipakai beberapa negara (mis. +1)
  /// memakai negara utamanya (urutan [semua]).
  static CountryDialCode? byDialCode(String dialCode) {
    for (final c in semua) {
      if (c.dialCode == dialCode) return c;
    }
    return null;
  }

  /// Pencarian berdasarkan nama (ID/EN), kode ISO, atau kode telepon.
  static List<CountryDialCode> cari(String query) {
    final q = query.trim().toLowerCase().replaceFirst(RegExp(r'^\+'), '');
    if (q.isEmpty) return semua;
    return semua
        .where(
          (c) =>
              c.nameId.toLowerCase().contains(q) ||
              c.nameEn.toLowerCase().contains(q) ||
              c.iso.toLowerCase() == q ||
              c.dialCode.startsWith(q),
        )
        .toList(growable: false);
  }

  /// Menggabungkan negara terpilih + nomor yang diketik menjadi E.164.
  ///
  /// - Pemisah (spasi, "-", ".", "(", ")") dibuang.
  /// - Awalan trunk lokal (mis. "0" pada 0812…) dibuang bila perlu.
  /// - Kode negara yang terlanjur diketik ulang (mis. "62812…" dengan +62
  ///   terpilih) tidak digandakan.
  /// - Bila pengguna menempel nomor lengkap "+…"/"00…", nomor itu dipakai apa
  ///   adanya (lihat [negaraDariNomor] untuk menyesuaikan pemilih).
  static NomorInternasional gabungkan(CountryDialCode negara, String nomor) {
    final bersih = PhoneClassifier.bersihkan(nomor);
    if (bersih.startsWith('+')) {
      final hasil = PhoneClassifier.analisis(bersih);
      return NomorInternasional(hasil.ok ? hasil.nomor : null, hasil);
    }
    if (bersih.isEmpty) {
      return NomorInternasional(null, PhoneClassifier.analisis(''));
    }
    final kode = negara.dialCode;
    final kandidat = <String>[
      '+$kode$bersih',
      if (bersih.startsWith('0')) '+$kode${bersih.replaceFirst(RegExp('^0+'), '')}',
      if (bersih.startsWith(kode)) '+$bersih',
    ];
    HasilNomorTelepon? pertama;
    for (final k in kandidat) {
      final hasil = PhoneClassifier.analisis(k);
      pertama ??= hasil;
      if (hasil.ok && hasil.kodeNegara == kode) {
        return NomorInternasional(hasil.nomor, hasil);
      }
    }
    return NomorInternasional(null, pertama!);
  }

  /// Memecah nomor tersimpan (E.164 atau format lama "08…") menjadi negara +
  /// nomor lokal untuk mengisi form. Format lama 08… = Indonesia.
  static (CountryDialCode, String) pisahkan(String nomorTersimpan) {
    final bersih = PhoneClassifier.bersihkan(nomorTersimpan);
    if (bersih.isEmpty) return (indonesia, '');
    if (!bersih.startsWith('+')) {
      return (indonesia, bersih.replaceFirst(RegExp('^0+'), ''));
    }
    final negara = negaraDariNomor(bersih);
    if (negara == null) return (indonesia, bersih);
    return (negara, bersih.substring(1 + negara.dialCode.length));
  }

  /// Negara dari nomor internasional "+…" (null bila tidak dikenali).
  static CountryDialCode? negaraDariNomor(String nomor) {
    final hasil = PhoneClassifier.analisis(nomor);
    final kode = hasil.kodeNegara;
    if (kode == null) return null;
    final iso = hasil.iso;
    return (iso == null ? null : byIso(iso)) ?? byDialCode(kode);
  }
}
