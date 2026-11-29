import 'package:flutter/material.dart';

import '../../../category/domain/entities/place.dart';
import '../../../category/domain/kategori_icon.dart';

/// Pemetaan kategori / jenis marker ke ikon & emoji.
class PlaceIcons {
  const PlaceIcons._();

  /// Emoji KATEGORI tempat (satu-satunya pemakaian emoji di aplikasi):
  /// pilihan admin dari backend (`icon_kategori`), fallback sesuai nama kategori.
  /// Satu mekanisme untuk semua tampilan (marker, filter, kartu, rekomendasi).
  static String emoji(Place place, {String? categoryEmoji}) =>
      KategoriIcon.resolve(categoryEmoji ?? place.categoryEmoji, namaKategori: place.categoryName);

  static IconData category(String key) {
    switch (key) {
      case 'photo_spot':
        return Icons.camera_alt_outlined;
      case 'culinary':
        return Icons.restaurant_outlined;
      case 'cafe':
        return Icons.local_cafe_outlined;
      case 'souvenir':
        return Icons.card_giftcard_outlined;
      case 'history':
        return Icons.account_balance_outlined;
      case 'toilet':
        return Icons.wc_outlined;
      case 'mosque':
        return Icons.mosque_outlined;
      case 'lodging':
        return Icons.hotel_outlined;
      default:
        return Icons.place_outlined;
    }
  }

  static IconData marker(Place place) {
    switch (place.markerIconKey ?? place.categoryKey) {
      case 'photo_spot':
        return Icons.camera_alt_rounded;
      case 'culinary':
        return Icons.restaurant_rounded;
      case 'cafe':
        return Icons.local_cafe_rounded;
      case 'souvenir':
        return Icons.card_giftcard_rounded;
      case 'history':
        return Icons.account_balance_rounded;
      case 'museum':
        return Icons.museum_rounded;
      case 'toilet':
        return Icons.wc_rounded;
      case 'mosque':
        return Icons.mosque_rounded;
      case 'lodging':
        return Icons.hotel_rounded;
      default:
        return Icons.place_rounded;
    }
  }
}
