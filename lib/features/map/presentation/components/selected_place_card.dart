import 'package:flutter/material.dart';

import '../../../../core/components/app_network_image.dart';
import '../../../../core/components/app_emoji.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/utils/formatters.dart';
import '../../../category/domain/entities/place.dart';
import 'place_icons.dart';

/// Kartu ringkas tempat terpilih di bagian bawah peta.
class SelectedPlaceCard extends StatelessWidget {
  final Place place;
  final int distanceMeters;
  final VoidCallback onTap;

  /// Emoji kategori tempat (default dari jenis kategori).
  final String? emoji;

  /// Tombol "Rute ke sini" (rute mengikuti jalan dari posisi pengguna).
  final VoidCallback? onRoute;

  const SelectedPlaceCard({
    super.key,
    required this.place,
    required this.distanceMeters,
    required this.onTap,
    this.onRoute,
    this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 6,
      shadowColor: AppColors.shadow(0.3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              AppNetworkImage(
                source: place.imagePath,
                isNetwork: place.isNetwork,
                width: 74,
                height: 74,
                borderRadius: BorderRadius.circular(14),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warningSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFFEDD5)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppEmoji(emoji ?? PlaceIcons.emoji(place), size: 14),
                              const SizedBox(width: 4),
                              Text(
                                place.categoryName,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: Color(0xFF888888),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              Formatters.distance(distanceMeters),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF666666),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onRoute != null)
                IconButton.filledTonal(
                  tooltip: AppLanguage.t('Rute ke sini', 'Directions'),
                  onPressed: onRoute,
                  icon: const Icon(Icons.directions_rounded, color: AppColors.primary),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
