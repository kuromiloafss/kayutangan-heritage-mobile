import '../../../../core/constants/assets.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/jadwal_operasional.dart';
import '../../domain/entities/kategori.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/review.dart';
import '../../domain/kategori_icon.dart';

typedef MediaUrlResolver = String? Function(String? path);

/// Pemetaan JSON katalog backend (`kategori_tempat`, `tempat_wisata`,
/// `ulasan`) ke entitas domain yang dipakai UI.
class CatalogModel {
  const CatalogModel._();

  /// Kunci kategori = ID kategori di database (stabil, tidak tertukar walau
  /// nama mirip). Tempat tanpa kategori memakai [uncategorizedKey].
  static const uncategorizedKey = 'tanpa-kategori';

  static String categoryKeyOf(Object? kategoriId) =>
      Json.stringOrNull(kategoriId) ?? uncategorizedKey;

  /// Kunci IKON (PlaceIcons) yang diturunkan dari nama kategori. Hanya untuk
  /// tampilan — bukan identitas kategori.
  static String iconKeyFor(String categoryName) {
    final name = categoryName.trim().toLowerCase();
    if (name.isEmpty) return 'place';
    if (name.contains('foto')) return 'photo_spot';
    if (name.contains('kuliner') || name.contains('makan')) return 'culinary';
    if (name.contains('cafe') || name.contains('kafe') || name.contains('kopi')) {
      return 'cafe';
    }
    if (name.contains('cinderamata') ||
        name.contains('oleh') ||
        name.contains('souvenir')) {
      return 'souvenir';
    }
    if (name.contains('sejarah') || name.contains('budaya')) return 'history';
    if (name.contains('toilet')) return 'toilet';
    if (name.contains('masjid') || name.contains('mushola')) return 'mosque';
    if (name.contains('penginapan') ||
        name.contains('hotel') ||
        name.contains('homestay')) {
      return 'lodging';
    }
    return 'place';
  }

  static Kategori kategori(Map<String, dynamic> json) => Kategori(
    id: Json.string(json['id']),
    title: Json.string(json['nama_kategori']),
    // Emoji pilihan admin; kosong / tidak dikenali -> ikon sesuai nama kategori.
    emoji: KategoriIcon.resolve(Json.stringOrNull(json['icon_kategori']), namaKategori: Json.string(json['nama_kategori'])),
  );

  static Place place(
    Map<String, dynamic> json,
    MediaUrlResolver resolveMediaUrl, {
    List<Map<String, dynamic>> photos = const [],
  }) {
    final categoryName = Json.stringOrNull(json['nama_kategori']) ?? 'Tanpa Kategori';
    final photoUrls = [
      for (final photo in photos)
        ?resolveMediaUrl(Json.stringOrNull(photo['url_foto'])),
    ];
    final mainPhoto =
        resolveMediaUrl(Json.stringOrNull(json['foto_utama'])) ??
        (photoUrls.isEmpty ? null : photoUrls.first);
    final hasPhoto = mainPhoto != null;
    final cover = mainPhoto ?? AppAssets.gerejaKayutangan;
    final jadwal = jadwalOperasional(json['jadwal_operasional'], catatan: Json.stringOrNull(json['jam_operasional']));
    final status = statusOperasional(json['status_operasional']);
    // Ringkasan singkat: status terkini dari server, lalu catatan lama.
    final ringkasanJam = status != null
        ? '${status.label} · ${status.keterangan}'
        : Json.string(json['jam_operasional'], '-');

    return Place(
      id: Json.string(json['id']),
      title: Json.string(json['nama_tempat']),
      categoryKey: categoryKeyOf(json['kategori_id']),
      categoryName: categoryName,
      markerIconKey: iconKeyFor(categoryName),
      categoryEmoji: Json.stringOrNull(json['icon_kategori']),
      description: Json.string(json['deskripsi']),
      imagePath: cover,
      isNetwork: hasPhoto,
      initialRating: Json.decimal(json['rating_rata']) ?? 0,
      operationalHours: ringkasanJam,
      images: photoUrls.isEmpty ? [cover] : photoUrls,
      galleryImages: photoUrls,
      latitude: Json.decimal(json['latitude']),
      longitude: Json.decimal(json['longitude']),
      jadwal: jadwal,
      statusOperasional: status,
    );
  }

  static AturanJam _aturan(Map<String, dynamic> json) => AturanJam(
    tutup: json['tutup'] == true,
    buka24Jam: json['buka_24_jam'] == true,
    jamBuka: Json.stringOrNull(json['jam_buka']),
    jamTutup: Json.stringOrNull(json['jam_tutup']),
  );

  static JadwalOperasional? jadwalOperasional(Object? value, {String? catatan}) {
    if (value is! Map) return catatan == null ? null : JadwalOperasional(catatan: catatan);
    final json = value.cast<String, dynamic>();
    return JadwalOperasional(
      mingguan: [
        for (final item in (json['mingguan'] as List? ?? const []))
          if (item is Map)
            () {
              final m = item.cast<String, dynamic>();
              final a = _aturan(m);
              return JadwalHarian(
                hari: Json.integer(m['hari']),
                tutup: a.tutup,
                buka24Jam: a.buka24Jam,
                jamBuka: a.jamBuka,
                jamTutup: a.jamTutup,
              );
            }(),
      ],
      khusus: [
        for (final item in (json['khusus'] as List? ?? const []))
          if (item is Map && Json.calendarDate(item['tanggal']) != null)
            () {
              final m = item.cast<String, dynamic>();
              final a = _aturan(m);
              return JadwalKhusus(
                tanggal: Json.calendarDate(m['tanggal'])!,
                tutup: a.tutup,
                buka24Jam: a.buka24Jam,
                jamBuka: a.jamBuka,
                jamTutup: a.jamTutup,
                keterangan: Json.stringOrNull(m['keterangan']),
              );
            }(),
      ],
      catatan: Json.stringOrNull(json['catatan']) ?? catatan,
    );
  }

  static StatusOperasional? statusOperasional(Object? value) {
    if (value is! Map) return null;
    final json = value.cast<String, dynamic>();
    final status = switch (Json.string(json['status'])) {
      'buka' => StatusBuka.buka,
      'akan_tutup' => StatusBuka.akanTutup,
      'tutup' => StatusBuka.tutup,
      _ => StatusBuka.tidakDiketahui,
    };
    return StatusOperasional(
      status: status,
      label: Json.string(json['label'], StatusOperasional.tidakDiketahui.label),
      keterangan: Json.string(json['keterangan']),
      jadwalKhusus: Json.stringOrNull(json['jadwal_khusus']),
    );
  }

  static Review review(
    Map<String, dynamic> json, [
    MediaUrlResolver? resolveMediaUrl,
  ]) => Review(
    id: Json.stringOrNull(json['id']),
    userId: Json.stringOrNull(json['user_id']),
    userName: Json.string(json['nama_pengguna'], 'Pengunjung'),
    rating: Json.decimal(json['rating']) ?? 0,
    createdAt: Json.date(json['created_at']) ?? DateTime.now(),
    comment: Json.string(json['komentar']),
    edited: json['updated_at'] != null,
    photoUrls: [
      for (final photo in (json['foto'] as List? ?? const []))
        if (photo is Map)
          ?(resolveMediaUrl ?? (String? p) => p)(Json.stringOrNull(photo['url_foto'])),
    ],
  );
}
