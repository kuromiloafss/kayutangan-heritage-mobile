import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/text_input.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/services/photo_picker_service.dart';
import '../../domain/entities/foto_lampiran.dart';
import '../../../../core/localization/app_language.dart';
import '../../domain/usecases/tambah_ulasan.dart';
import '../viewmodels/place_detail_view_model.dart';

/// Bottom sheet tulis ulasan. Nama pengulas diambil dari akun yang login
/// sehingga pengguna tidak perlu mengetik ulang namanya.
class AddReviewSheet extends StatefulWidget {
  final PlaceDetailViewModel vm;
  final String reviewerName;

  const AddReviewSheet({
    super.key,
    required this.vm,
    required this.reviewerName,
  });

  static Future<bool?> show(
    BuildContext context, {
    required PlaceDetailViewModel vm,
    required String reviewerName,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddReviewSheet(vm: vm, reviewerName: reviewerName),
    );
  }

  @override
  State<AddReviewSheet> createState() => _AddReviewSheetState();
}

class _AddReviewSheetState extends State<AddReviewSheet> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  double _rating = 5;

  /// Foto terpilih (preview sebelum dikirim). Tetap ada bila kirim gagal.
  final List<FotoLampiran> _photos = [];
  final List<String> _photoErrors = [];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String? _validateComment(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return AppLanguage.t('Ulasan wajib diisi', 'Review is required');
    }
    if (text.length < TambahUlasan.minCommentLength) {
      return AppLanguage.t(
        'Ulasan minimal ${TambahUlasan.minCommentLength} karakter',
        'Review must be at least ${TambahUlasan.minCommentLength} characters',
      );
    }
    return null;
  }

  Future<void> _pick({required bool camera}) async {
    final picker = context.deps.photoPickerService;
    final sisa = TambahUlasan.maxPhotos - _photos.length;
    if (sisa <= 0) return;
    final result = camera ? await picker.pickFromCamera() : await picker.pickFromGallery(limit: sisa);
    if (!mounted) return;
    if (result.failure != null) {
      AppSnackbar.error(
        context,
        result.failure == PhotoPickFailure.permissionDenied
            ? AppLanguage.t('Izin kamera/galeri ditolak.', 'Camera/gallery permission denied.')
            : AppLanguage.t('Tidak dapat membuka kamera/galeri.', 'Cannot open camera/gallery.'),
      );
      return;
    }
    final errors = <String>[];
    final valid = <FotoLampiran>[];
    for (final image in result.images) {
      final photo = FotoLampiran(name: image.name, bytes: image.bytes);
      final error = TambahUlasan.validatePhoto(photo);
      if (error != null) {
        errors.add(error);
      } else if (_photos.length + valid.length >= TambahUlasan.maxPhotos) {
        errors.add(AppLanguage.t('Maksimal ${TambahUlasan.maxPhotos} foto per ulasan.', 'Up to ${TambahUlasan.maxPhotos} photos per review.'));
        break;
      } else {
        valid.add(photo);
      }
    }
    setState(() {
      _photos.addAll(valid);
      _photoErrors
        ..clear()
        ..addAll(errors);
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final added = await widget.vm.tambahUlasan(
      userName: widget.reviewerName,
      rating: _rating,
      comment: _commentController.text,
      photos: List.unmodifiable(_photos),
    );
    if (!mounted) return;
    if (!added) {
      // Teks, rating, dan foto tidak dihapus: pengguna cukup menekan Kirim lagi.
      AppSnackbar.error(context, widget.vm.errorMessage ?? '');
      return;
    }
    Navigator.pop(context, true);
  }

  Widget _photoSection() {
    final full = _photos.length >= TambahUlasan.maxPhotos;
    return Column(
      key: const ValueKey('lampiran-foto-ulasan'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              AppLanguage.t('Foto (${_photos.length}/${TambahUlasan.maxPhotos})', 'Photos (${_photos.length}/${TambahUlasan.maxPhotos})'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: full ? null : () => _pick(camera: false),
              icon: const Icon(Icons.photo_library_outlined, size: 16),
              label: Text(AppLanguage.t('Galeri', 'Gallery'), style: const TextStyle(fontSize: 12)),
            ),
            TextButton.icon(
              onPressed: full ? null : () => _pick(camera: true),
              icon: const Icon(Icons.photo_camera_outlined, size: 16),
              label: Text(AppLanguage.t('Kamera', 'Camera'), style: const TextStyle(fontSize: 12)),
            ),
          ],
        ),
        if (_photos.isNotEmpty)
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(_photos[index].bytes, width: 76, height: 76, fit: BoxFit.cover, semanticLabel: _photos[index].name),
                  ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: widget.vm.isSubmittingReview ? null : () => setState(() => _photos.removeAt(index)),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Icon(Icons.close, size: 14, color: Colors.white, semanticLabel: AppLanguage.t('Hapus foto ${index + 1}', 'Remove photo ${index + 1}')),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        for (final error in _photoErrors)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(error, style: const TextStyle(fontSize: 11, color: Color(0xFFB4232F))),
          ),
        Text(
          AppLanguage.t('JPG/PNG/WEBP, maks 5 MB per foto.', 'JPG/PNG/WEBP, max 5 MB each.'),
          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLanguage.t('Tulis Ulasan & Rating', 'Write a Review'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppLanguage.t(
                  'Bagikan pengalamanmu berkunjung ke tempat ini sebagai ${widget.reviewerName}',
                  'Share your visit experience as ${widget.reviewerName}',
                ),
                style: const TextStyle(fontSize: 12, color: Color(0xFF757575)),
              ),
              const SizedBox(height: 16),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final value = index + 1.0;
                    return IconButton(
                      tooltip: '$value',
                      icon: Icon(
                        index < _rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: AppColors.star,
                        size: 34,
                      ),
                      onPressed: () => setState(() => _rating = value),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 16),
              TextInput(
                controller: _commentController,
                hintText: AppLanguage.t(
                  'Tulis komentar atau ulasan kamu di sini...',
                  'Write your review here...',
                ),
                maxLines: 3,
                maxLength: TambahUlasan.maxCommentLength,
                textCapitalization: TextCapitalization.sentences,
                validator: _validateComment,
              ),
              const SizedBox(height: 12),
              _photoSection(),
              const SizedBox(height: 20),
              ListenableBuilder(
                listenable: widget.vm,
                builder: (context, _) => AppButton(
                  text: AppLanguage.t('Kirim Ulasan', 'Submit Review'),
                  height: 48,
                  isLoading: widget.vm.isSubmittingReview,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
