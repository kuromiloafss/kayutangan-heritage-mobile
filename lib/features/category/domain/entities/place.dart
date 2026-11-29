import 'jadwal_operasional.dart';

class Place {
  final String id;
  final String title;
  final String categoryKey;
  final String categoryName;
  final String description;
  final String imagePath;
  final bool isNetwork;
  final double initialRating;

  /// Ringkasan jam operasional (status terkini / catatan) untuk tampilan singkat.
  final String operationalHours;
  final List<String> images;

  /// Galeri foto dari admin (urutan & foto utama sama dengan Web).
  final List<String> galleryImages;
  final double? latitude;
  final double? longitude;
  final int? pinColor;
  final String? markerIconKey;

  /// Emoji kategori dari backend (`icon_kategori`, pilihan admin); null = belum diatur.
  final String? categoryEmoji;

  /// Jadwal terstruktur (null = belum tersedia / mode mock lama).
  final JadwalOperasional? jadwal;

  /// Status Buka/Akan Tutup/Tutup dari server (Asia/Jakarta).
  final StatusOperasional? statusOperasional;

  const Place({
    required this.id,
    required this.title,
    required this.categoryKey,
    required this.categoryName,
    required this.description,
    required this.imagePath,
    required this.initialRating,
    required this.operationalHours,
    required this.images,
    required this.galleryImages,
    this.isNetwork = false,
    this.latitude,
    this.longitude,
    this.pinColor,
    this.markerIconKey,
    this.categoryEmoji,
    this.jadwal,
    this.statusOperasional,
  });
}
