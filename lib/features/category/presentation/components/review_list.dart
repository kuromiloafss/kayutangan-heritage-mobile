import 'package:flutter/material.dart';

import '../../../../core/components/app_network_image.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/review.dart';

/// Daftar kartu ulasan pengunjung beserta foto lampirannya.
class ReviewList extends StatelessWidget {
  final List<Review> reviews;

  /// Aksi hapus hanya tampil untuk ulasan milik pengguna sendiri.
  final bool Function(Review review)? canDelete;
  final ValueChanged<Review>? onDelete;

  const ReviewList({super.key, required this.reviews, this.canDelete, this.onDelete});

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          AppLanguage.t(
            'Belum ada ulasan. Jadilah yang pertama!',
            'No reviews yet. Be the first!',
          ),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      );
    }
    return Column(
      children: [
        for (final review in reviews) ...[
          _ReviewCard(
            review: review,
            onDelete: onDelete != null && (canDelete?.call(review) ?? false) ? () => onDelete!(review) : null,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;
  final VoidCallback? onDelete;

  const _ReviewCard({required this.review, this.onDelete});

  void _openPhoto(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        child: InteractiveViewer(
          child: AppNetworkImage(source: url, fit: BoxFit.contain, semanticLabel: AppLanguage.t('Foto ulasan', 'Review photo')),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF222222),
                  ),
                ),
              ),
              Text(
                '${Formatters.relative(review.createdAt)}${review.edited ? AppLanguage.t(' · diedit', ' · edited') : ''}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: AppLanguage.t('Hapus ulasan', 'Delete review'),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFB4232F)),
                  onPressed: onDelete,
                ),
            ],
          ),
          const SizedBox(height: 4),
          RatingStars(rating: review.rating),
          const SizedBox(height: 6),
          Text(
            review.comment,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textBody,
              height: 1.35,
            ),
          ),
          if (review.photoUrls.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: review.photoUrls.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) => GestureDetector(
                  onTap: () => _openPhoto(context, review.photoUrls[index]),
                  child: AppNetworkImage(
                    key: ValueKey('foto-ulasan-${review.id}-$index'),
                    source: review.photoUrls[index],
                    width: 64,
                    height: 64,
                    borderRadius: BorderRadius.circular(10),
                    semanticLabel: AppLanguage.t('Foto ulasan ${index + 1}', 'Review photo ${index + 1}'),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class RatingStars extends StatelessWidget {
  final double rating;
  final double size;

  const RatingStars({super.key, required this.rating, this.size = 15});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${rating.toStringAsFixed(1)} / 5',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            5,
            (index) => Icon(
              index < rating.round()
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              size: size,
              color: AppColors.star,
            ),
          ),
        ),
      ),
    );
  }
}
