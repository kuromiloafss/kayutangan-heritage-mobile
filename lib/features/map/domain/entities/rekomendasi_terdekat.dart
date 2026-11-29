import '../../../category/domain/entities/place.dart';

/// Satu rekomendasi: tempat dari database + jarak (dihitung server) +
/// alasan dari AI (atau berbasis data bila AI tidak tersedia).
class ItemRekomendasi {
  final Place place;
  final int jarakMeter;
  final String jarakTeks;
  final String alasan;

  /// true = alasan ditulis AI; false = disusun dari data.
  final bool alasanDariAi;

  const ItemRekomendasi({
    required this.place,
    required this.jarakMeter,
    required this.jarakTeks,
    required this.alasan,
    this.alasanDariAi = false,
  });
}

class RekomendasiTerdekat {
  /// 'ai' | 'fallback' | 'data'
  final String sumber;
  final String pesan;
  final int radiusMeter;
  final List<ItemRekomendasi> items;

  const RekomendasiTerdekat({
    required this.sumber,
    required this.pesan,
    required this.radiusMeter,
    required this.items,
  });

  bool get dariAi => sumber == 'ai';
}
