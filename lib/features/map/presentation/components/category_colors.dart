import 'package:flutter/material.dart';

/// Pemetaan warna kategori TERPUSAT untuk marker, filter, dan legenda peta.
///
/// - Deterministik: kategori diurutkan menurut ID (dari backend) lalu diberi
///   warna dari palet tetap — warna tidak acak dan sama setiap kali dibuka.
/// - Kategori berbeda mendapat warna berbeda (hingga [palette].length
///   kategori); kategori baru dari admin otomatis mendapat warna berikutnya.
/// - Palet dipilih kontras terhadap latar peta (jalan putih/abu, taman hijau
///   muda) dan tetap terbaca dengan ikon putih di atasnya.
class CategoryColors {
  const CategoryColors._();

  static const palette = <Color>[
    Color(0xFFD62828), // merah
    Color(0xFF1D4ED8), // biru
    Color(0xFFD35400), // oranye
    Color(0xFF7C3AED), // ungu
    Color(0xFF0F766E), // teal
    Color(0xFFC2185B), // magenta
    Color(0xFF6D4C41), // cokelat
    Color(0xFF0277BD), // biru langit tua
    Color(0xFF3F6212), // hijau zaitun
    Color(0xFF9A3412), // bata
    Color(0xFF4338CA), // indigo
    Color(0xFF334155), // abu kebiruan
  ];

  /// Tempat tanpa kategori (kunci sama dengan `CatalogModel.uncategorizedKey`).
  static const uncategorized = Color(0xFF6B7280);
  static const uncategorizedKey = 'tanpa-kategori';

  static int _compare(String a, String b) {
    final na = int.tryParse(a);
    final nb = int.tryParse(b);
    if (na != null && nb != null) return na.compareTo(nb);
    if (na != null) return -1;
    if (nb != null) return 1;
    return a.compareTo(b);
  }

  /// Warna untuk setiap ID kategori (urut ID -> palet).
  static Map<String, Color> assign(Iterable<String> categoryIds) {
    final ids = categoryIds.where((id) => id != uncategorizedKey).toSet().toList()..sort(_compare);
    return {
      for (var i = 0; i < ids.length; i++) ids[i]: palette[i % palette.length],
      uncategorizedKey: uncategorized,
    };
  }

  /// Warna cadangan (deterministik) untuk kategori yang tidak ada di daftar.
  static Color fallback(String id) {
    final n = int.tryParse(id) ?? id.codeUnits.fold<int>(0, (sum, c) => sum + c);
    return palette[n.abs() % palette.length];
  }
}
