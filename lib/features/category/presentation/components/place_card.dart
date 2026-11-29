import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_network_image.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../domain/entities/place.dart';

class PlaceCard extends StatelessWidget {
  final Place item;
  final VoidCallback onDetailTap;

  const PlaceCard({super.key, required this.item, required this.onDetailTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEBEBEB)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppNetworkImage(
            source: item.imagePath,
            isNetwork: item.isNetwork,
            width: double.infinity,
            height: 160,
            semanticLabel: item.title,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.star,
                      size: 16,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      item.initialRating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF757575),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  text: AppLanguage.t('Selengkapnya', 'See Details'),
                  trailingIcon: Icons.chevron_right_rounded,
                  height: 44,
                  onPressed: onDetailTap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
