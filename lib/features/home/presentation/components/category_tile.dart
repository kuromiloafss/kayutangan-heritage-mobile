import 'package:flutter/material.dart';

import '../../../../core/components/app_emoji.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../../category/domain/entities/kategori.dart';
import '../../../category/domain/kategori_icon.dart';

/// Tile kategori (emoji + nama) yang dipakai di grid beranda & dialog
/// semua kategori (sebelumnya diduplikasi di dua tempat).
class CategoryTile extends StatelessWidget {
  final Kategori category;
  final VoidCallback onTap;
  final double emojiSize;
  final double fontSize;
  final double radius;

  const CategoryTile({
    super.key,
    required this.category,
    required this.onTap,
    this.emojiSize = 34,
    this.fontSize = 11,
    this.radius = 16,
  });

  String get _label {
    final translated = AppLanguage.tr(category.id);
    return translated == category.id ? category.title : translated;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: const Color(0xFFECECEC)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Emoji kategori dari backend (pilihan admin), berwarna & terpusat.
              AppEmoji(
                KategoriIcon.resolve(category.emoji, namaKategori: category.title),
                key: Key('emoji-kategori-${category.id}'),
                size: emojiSize,
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  _label,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF2C2C2C),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
