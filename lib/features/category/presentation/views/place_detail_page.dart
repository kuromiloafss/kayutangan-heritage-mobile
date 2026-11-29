import 'package:flutter/material.dart';

import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/app_network_image.dart';
import '../../../../core/components/place_action_buttons.dart';
import '../../../../core/components/photo_gallery_viewer.dart';
import '../../../../core/components/state_views.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/review.dart';
import '../components/add_review_sheet.dart';
import '../components/operational_hours.dart';
import '../components/review_list.dart';
import '../viewmodels/place_detail_view_model.dart';

class PlaceDetailPage extends StatefulWidget {
  final PlaceDetailArgs args;

  const PlaceDetailPage({super.key, required this.args});

  @override
  State<PlaceDetailPage> createState() => _PlaceDetailPageState();
}

class _PlaceDetailPageState extends State<PlaceDetailPage> {
  late final PlaceDetailViewModel _vm;
  final PageController _pageController = PageController();
  final ValueNotifier<int> _activeImageIndex = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _vm = context.deps.createPlaceDetailViewModel()
      ..currentUserId = context.deps.authViewModel.user?.id
      ..ambilDetail(
        widget.args.placeId,
        categoryTitle: widget.args.categoryTitle,
      );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _activeImageIndex.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _openAddReviewSheet() async {
    final user = context.deps.authViewModel.user;
    if (user == null) return;
    final added = await AddReviewSheet.show(
      context,
      vm: _vm,
      reviewerName: user.name.isEmpty ? user.email : user.name,
    );
    if (added == true && mounted) {
      AppSnackbar.success(
        context,
        AppLanguage.t('Terima kasih atas ulasanmu!', 'Thanks for your review!'),
      );
    }
  }

  Future<void> _deleteReview(Review review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.t('Hapus ulasan?', 'Delete review?')),
        content: Text(AppLanguage.t('Ulasan dan fotonya akan dihapus.', 'The review and its photos will be deleted.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(AppLanguage.t('Batal', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(AppLanguage.t('Hapus', 'Delete'))),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await _vm.hapusUlasan(review);
    if (!mounted) return;
    if (deleted) {
      AppSnackbar.success(context, AppLanguage.t('Ulasan dihapus.', 'Review deleted.'));
    } else {
      AppSnackbar.error(context, _vm.errorMessage ?? '');
    }
  }

  /// [withRoute] true = Petunjuk Arah; false = Tampilkan di Maps (lokasi saja).
  void _openRoute(Place place, {bool withRoute = true}) {
    if (place.latitude == null || place.longitude == null) {
      AppSnackbar.info(
        context,
        AppLanguage.t(
          'Koordinat lokasi tempat ini belum tersedia.',
          'Location coordinates for this place are not available yet.',
        ),
      );
      return;
    }
    context.deps.openMapForPlace(place.id, withRoute: withRoute);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final place = _vm.place;
        if (place == null) {
          return Scaffold(
            appBar: AppBar(),
            body: _vm.hasError
                ? ErrorStateView(
                    message: _vm.errorMessage ?? '',
                    onRetry: _vm.retry,
                  )
                : const LoadingStateView(),
          );
        }
        return _buildContent(context, place);
      },
    );
  }

  /// Galeri layar penuh (swipe, pinch/double tap zoom, tutup).
  void _openGallery(Place place, int index) {
    PhotoGalleryViewer.open(
      context,
      images: place.galleryImages,
      initialIndex: index,
      title: place.title,
      isNetwork: place.isNetwork,
    );
  }

  Widget _buildContent(BuildContext context, Place place) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    // Seluruh foto tempat dari Backend Utama; tanpa foto -> placeholder (bukan gambar dummy).
    final images = place.galleryImages;
    final hasPhotos = images.isNotEmpty;

    return Scaffold(
      body: Stack(
        children: [
          // 1. Carousel gambar header
          SizedBox(
            height: screenHeight * 0.40,
            width: double.infinity,
            child: hasPhotos
                ? PageView.builder(
                    key: const Key('carousel-foto-tempat'),
                    controller: _pageController,
                    itemCount: images.length,
                    onPageChanged: (index) => _activeImageIndex.value = index,
                    itemBuilder: (context, index) => GestureDetector(
                      key: Key('foto-tempat-$index'),
                      onTap: () => _openGallery(place, index),
                      child: AppNetworkImage(
                        source: images[index],
                        isNetwork: place.isNetwork,
                        width: double.infinity,
                        height: screenHeight * 0.40,
                        semanticLabel: '${place.title} ${index + 1}',
                      ),
                    ),
                  )
                : const _NoPhotoHeader(),
          ),
          if (hasPhotos)
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: ValueListenableBuilder<int>(
                    valueListenable: _activeImageIndex,
                    builder: (context, active, _) => _PhotoCounter(
                      current: active + 1,
                      total: images.length,
                      onTap: () => _openGallery(place, active),
                    ),
                  ),
                ),
              ),
            ),

          // 2. Tombol kembali
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.35),
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ),

          // 3. Panel konten
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: screenHeight * 0.67,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  if (hasPhotos && images.length > 1)
                    ValueListenableBuilder<int>(
                      valueListenable: _activeImageIndex,
                      builder: (context, activeIndex, _) => _CarouselDots(
                        count: images.length,
                        activeIndex: activeIndex,
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
                      child: _PlaceInfo(
                        place: place,
                        vm: _vm,
                        onAddReview: _openAddReviewSheet,
                        onOpenRoute: () => _openRoute(place),
                        onShowOnMap: () => _openRoute(place, withRoute: false),
                        onDeleteReview: _deleteReview,
                        onOpenPhoto: (index) => _openGallery(place, index),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Penunjuk posisi foto (mis. "2 / 5") — ditekan membuka galeri layar penuh.
class _PhotoCounter extends StatelessWidget {
  final int current;
  final int total;
  final VoidCallback onTap;

  const _PhotoCounter({required this.current, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.black.withValues(alpha: 0.45),
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.photo_library_outlined, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(
              '$current / $total',
              key: const Key('penunjuk-foto'),
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Tempat yang belum punya foto di Backend Utama.
class _NoPhotoHeader extends StatelessWidget {
  const _NoPhotoHeader();

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('tanpa-foto'),
    color: AppColors.primarySurfaceAlt,
    alignment: Alignment.center,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.image_not_supported_outlined, size: 48, color: AppColors.primaryMuted),
        const SizedBox(height: 8),
        Text(
          AppLanguage.t('Belum ada foto untuk tempat ini', 'No photos for this place yet'),
          style: const TextStyle(fontSize: 13, color: AppColors.primaryDark),
        ),
      ],
    ),
  );
}

class _CarouselDots extends StatelessWidget {
  final int count;
  final int activeIndex;

  const _CarouselDots({required this.count, required this.activeIndex});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        count,
        (index) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: activeIndex == index ? 16 : 6,
          height: 5,
          decoration: BoxDecoration(
            color: activeIndex == index
                ? AppColors.primary
                : Colors.grey.shade300,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}

class _PlaceInfo extends StatelessWidget {
  final Place place;
  final PlaceDetailViewModel vm;
  final VoidCallback onAddReview;
  final VoidCallback onOpenRoute;
  final VoidCallback onShowOnMap;
  final ValueChanged<Review> onDeleteReview;
  final ValueChanged<int> onOpenPhoto;

  const _PlaceInfo({
    required this.place,
    required this.vm,
    required this.onAddReview,
    required this.onOpenRoute,
    required this.onShowOnMap,
    required this.onDeleteReview,
    required this.onOpenPhoto,
  });

  @override
  Widget build(BuildContext context) {
    const bodyStyle = TextStyle(
      fontSize: 12,
      color: Color(0xFF616161),
      height: 1.5,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          place.title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          vm.categoryOverride ?? place.categoryName,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.heritageBrown,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.star_rounded, color: AppColors.star, size: 18),
            const SizedBox(width: 4),
            Text(
              vm.averageRating.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              AppLanguage.t(
                '(${vm.reviews.length} ulasan)',
                '(${vm.reviews.length} reviews)',
              ),
              style: const TextStyle(fontSize: 13, color: Color(0xFF757575)),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          AppLanguage.t('Deskripsi', 'Description'),
          style: AppTextStyles.sectionTitle,
        ),
        const SizedBox(height: 6),
        Text(place.description, style: bodyStyle),
        const SizedBox(height: 18),
        Text(
          AppLanguage.t('Jam Operasional', 'Opening Hours'),
          style: AppTextStyles.sectionTitle,
        ),
        const SizedBox(height: 6),
        OperationalHoursSection(place: place),
        const SizedBox(height: 22),
        if (place.galleryImages.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLanguage.t('Galeri Foto', 'Photo Gallery'),
                style: AppTextStyles.sectionTitle,
              ),
              Text(
                AppLanguage.t(
                  '${place.galleryImages.length} Foto',
                  '${place.galleryImages.length} Photos',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.heritageBrown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 85,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: place.galleryImages.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) => Semantics(
                button: true,
                label: AppLanguage.t('Buka foto ${index + 1}', 'Open photo ${index + 1}'),
                child: GestureDetector(
                  key: Key('thumbnail-foto-$index'),
                  onTap: () => onOpenPhoto(index),
                  child: AppNetworkImage(
                    source: place.galleryImages[index],
                    isNetwork: place.isNetwork,
                    width: 110,
                    height: 85,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                AppLanguage.t('Ulasan Pengunjung', 'Visitor Reviews'),
                style: AppTextStyles.sectionTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              onPressed: onAddReview,
              icon: const Icon(Icons.add_comment_outlined, size: 16),
              label: Text(
                AppLanguage.t('Beri Ulasan', 'Add Review'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ReviewList(
          reviews: vm.reviews,
          canDelete: vm.canDelete,
          onDelete: onDeleteReview,
        ),
        const SizedBox(height: 28),
        // Satu standar tombol aksi tempat (sama dengan kartu Rekomendasi AI).
        PlaceActionBar(
          actions: {
            PlaceAction.showOnMap: onShowOnMap,
            PlaceAction.directions: onOpenRoute,
          },
        ),
      ],
    );
  }
}
