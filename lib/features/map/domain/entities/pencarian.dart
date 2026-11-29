import '../../../category/domain/entities/place.dart';
import 'geo_point.dart';

/// Lokasi umum dari layanan pencarian eksternal (Geoapify via backend).
/// BUKAN tempat wisata resmi Kayutangan.
class LokasiEksternal {
  final String nama;
  final String? alamat;
  final GeoPoint point;

  const LokasiEksternal({required this.nama, required this.point, this.alamat});
}

/// Hasil pencarian peta: tempat resmi (diprioritaskan) & lokasi umum.
class HasilPencarian {
  final String query;
  final List<Place> tempat;
  final List<LokasiEksternal> lokasiLain;

  /// false = pencarian lokasi umum belum dikonfigurasi / mode mock.
  final bool eksternalTersedia;

  /// Pesan bila pencarian lokasi umum gagal (tempat resmi tetap tampil).
  final String? eksternalError;

  const HasilPencarian({
    required this.query,
    this.tempat = const [],
    this.lokasiLain = const [],
    this.eksternalTersedia = false,
    this.eksternalError,
  });

  bool get kosong => tempat.isEmpty && lokasiLain.isEmpty;
}
