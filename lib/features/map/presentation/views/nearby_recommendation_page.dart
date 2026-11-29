import 'package:flutter/material.dart';

import '../../../../core/localization/app_language.dart';
import 'nearby_recommendation_view.dart';

/// Entry point AI di peta (ikon yang sama dengan AI Tour Guide sebelumnya):
/// hanya Rekomendasi AI Terdekat — tidak ada fitur percakapan.
class NearbyRecommendationPage extends StatelessWidget {
  const NearbyRecommendationPage({super.key});

  /// Membuka halaman; hasil = aksi yang dipilih (tampilkan di peta / petunjuk arah).
  static Future<HasilAksiRekomendasi?> open(BuildContext context) =>
      Navigator.of(context).push<HasilAksiRekomendasi>(
        MaterialPageRoute(builder: (_) => const NearbyRecommendationPage()),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLanguage.t('Rekomendasi AI', 'AI Picks')),
      ),
      // Latar section hijau sangat muda (palet khusus fitur Rekomendasi AI).
      backgroundColor: RekomendasiColors.sangatMuda,
      body: const SafeArea(child: NearbyRecommendationView()),
    );
  }
}
