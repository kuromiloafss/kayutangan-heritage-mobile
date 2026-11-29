import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_card.dart';
import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/state_views.dart';
import '../../../../core/components/text_input.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/services/camera_service.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../category/domain/entities/place.dart';
import '../../domain/usecases/kirim_foto_tempat.dart';
import '../viewmodels/place_photo_view_model.dart';

/// Halaman khusus admin untuk mendokumentasikan foto tempat wisata.
/// Akses dijaga di router (role admin) dan dicek ulang di use case.
class PlacePhotoCapturePage extends StatefulWidget {
  const PlacePhotoCapturePage({super.key});

  @override
  State<PlacePhotoCapturePage> createState() => _PlacePhotoCapturePageState();
}

class _PlacePhotoCapturePageState extends State<PlacePhotoCapturePage> {
  late final PlacePhotoViewModel _vm;
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _vm = context.deps.createPlacePhotoViewModel()..load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await _vm.submit(note: _noteController.text);
    if (!mounted) return;
    if (ok) {
      _noteController.clear();
      AppSnackbar.success(
        context,
        AppLanguage.t(
          'Foto masuk antrean unggah.',
          'Photo added to the upload queue.',
        ),
      );
    } else if (_vm.errorMessage != null) {
      AppSnackbar.error(context, _vm.errorMessage!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLanguage.t('Dokumentasi Foto Tempat', 'Place Photo Documentation'),
        ),
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          if (!_vm.isAdmin) {
            return EmptyStateView(
              icon: Icons.lock_outline_rounded,
              title: AppLanguage.t('Akses Ditolak', 'Access Denied'),
              message: AppLanguage.t(
                'Fitur ini hanya tersedia untuk admin.',
                'This feature is only available for admins.',
              ),
            );
          }
          if (_vm.isLoading) return const LoadingStateView();
          if (_vm.hasError && _vm.places.isEmpty) {
            return ErrorStateView(
              message: _vm.errorMessage ?? '',
              onRetry: _vm.load,
            );
          }
          return _buildContent();
        },
      ),
    );
  }

  Widget _buildContent() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppLanguage.t('Tempat Wisata', 'Tourist Place'),
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<Place>(
              initialValue: _vm.selectedPlace,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.place_outlined),
              ),
              items: [
                for (final place in _vm.places)
                  DropdownMenuItem(
                    value: place,
                    child: Text(place.title, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _vm.selectPlace,
            ),
            const SizedBox(height: AppSpacing.xl),
            _PhotoArea(vm: _vm),
            if (_vm.cameraFailure != null) ...[
              const SizedBox(height: AppSpacing.md),
              _CameraFailureCard(vm: _vm),
            ],
            if (_vm.photo != null) ...[
              const SizedBox(height: AppSpacing.lg),
              _LocationTag(vm: _vm),
              const SizedBox(height: AppSpacing.lg),
              TextInput(
                controller: _noteController,
                hintText: AppLanguage.t(
                  'Catatan (opsional)',
                  'Note (optional)',
                ),
                prefixIcon: Icons.notes_rounded,
                maxLength: KirimFotoTempat.maxNoteLength,
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                text: AppLanguage.t('Kirim Foto', 'Submit Photo'),
                icon: Icons.cloud_upload_outlined,
                isLoading: _vm.isSubmitting,
                onPressed: _vm.canSubmit ? _submit : null,
              ),
            ],
            const SizedBox(height: AppSpacing.xxl),
            _SubmissionList(vm: _vm),
          ],
        ),
      ),
    );
  }
}

class _PhotoArea extends StatelessWidget {
  final PlacePhotoViewModel vm;

  const _PhotoArea({required this.vm});

  @override
  Widget build(BuildContext context) {
    final photo = vm.photo;
    if (photo == null) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          children: [
            const Icon(
              Icons.photo_camera_outlined,
              size: 56,
              color: AppColors.primaryMuted,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppLanguage.t(
                'Ambil foto tempat (JPG/PNG, maks. 5 MB).',
                'Take a photo of the place (JPG/PNG, max 5 MB).',
              ),
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              text: AppLanguage.t('Buka Kamera', 'Open Camera'),
              icon: Icons.camera_alt_rounded,
              isLoading: vm.isCapturing,
              onPressed: vm.capturePhoto,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Image.file(
              File(photo.path),
              fit: BoxFit.cover,
              cacheWidth: 1080,
              semanticLabel: AppLanguage.t('Pratinjau foto', 'Photo preview'),
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Color(0xFFEDEDED),
                child: Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${(photo.sizeBytes / 1024).toStringAsFixed(0)} KB · '
          '${Formatters.shortDate(photo.capturedAt)}',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: AppButton(
                text: AppLanguage.t('Ambil Ulang', 'Retake'),
                icon: Icons.refresh_rounded,
                variant: AppButtonVariant.outline,
                height: 46,
                isLoading: vm.isCapturing,
                onPressed: vm.retake,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AppButton(
                text: AppLanguage.t('Hapus', 'Discard'),
                icon: Icons.delete_outline_rounded,
                variant: AppButtonVariant.danger,
                height: 46,
                onPressed: vm.discardPhoto,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CameraFailureCard extends StatelessWidget {
  final PlacePhotoViewModel vm;

  const _CameraFailureCard({required this.vm});

  @override
  Widget build(BuildContext context) {
    final failure = vm.cameraFailure!;
    final message = switch (failure) {
      CameraFailure.permissionDenied => AppLanguage.t(
        'Izin kamera ditolak. Coba lagi, atau aktifkan melalui Pengaturan aplikasi bila sudah ditolak permanen.',
        'Camera permission denied. Try again, or enable it in app Settings if it was permanently denied.',
      ),
      CameraFailure.permissionPermanentlyDenied => AppLanguage.t(
        'Izin kamera ditolak permanen. Aktifkan melalui Pengaturan aplikasi.',
        'Camera permission permanently denied. Enable it in app Settings.',
      ),
      CameraFailure.unavailable => AppLanguage.t(
        'Kamera tidak dapat diakses pada perangkat ini.',
        'The camera cannot be accessed on this device.',
      ),
      CameraFailure.unsupportedFormat => AppLanguage.t(
        'Format foto tidak didukung. Gunakan JPG atau PNG.',
        'Unsupported photo format. Use JPG or PNG.',
      ),
      CameraFailure.tooLarge => AppLanguage.t(
        'Ukuran foto melebihi 5 MB.',
        'Photo size exceeds 5 MB.',
      ),
      CameraFailure.emptyFile => AppLanguage.t(
        'File foto kosong. Silakan ambil ulang.',
        'The photo file is empty. Please retake.',
      ),
      CameraFailure.cancelled => '',
    };
    final showSettings =
        failure == CameraFailure.permissionPermanentlyDenied ||
        failure == CameraFailure.permissionDenied;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.warning),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, color: AppColors.warning),
            ),
          ),
          TextButton(
            onPressed: showSettings ? vm.openAppSettings : vm.capturePhoto,
            child: Text(
              showSettings
                  ? AppLanguage.t('Pengaturan', 'Settings')
                  : AppLanguage.tr('retry'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationTag extends StatelessWidget {
  final PlacePhotoViewModel vm;

  const _LocationTag({required this.vm});

  @override
  Widget build(BuildContext context) {
    final coordinates = vm.coordinates;
    final issue = vm.locationIssue;
    final String text;
    if (coordinates != null) {
      text =
          '${coordinates.latitude.toStringAsFixed(5)}, '
          '${coordinates.longitude.toStringAsFixed(5)}';
    } else if (issue == LocationAccess.serviceDisabled) {
      text = AppLanguage.t('GPS tidak aktif.', 'GPS is turned off.');
    } else if (issue == LocationAccess.denied ||
        issue == LocationAccess.deniedForever) {
      text = AppLanguage.t(
        'Izin lokasi ditolak.',
        'Location permission denied.',
      );
    } else {
      text = AppLanguage.t(
        'Tandai lokasi foto (opsional)',
        'Tag photo location (optional)',
      );
    }

    return AppCard(
      child: ListTile(
        leading: Icon(
          coordinates != null
              ? Icons.location_on_rounded
              : Icons.location_searching_rounded,
          color: AppColors.primary,
        ),
        title: Text(text, style: const TextStyle(fontSize: 13)),
        trailing: vm.isLocating
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : TextButton(
                onPressed: issue == LocationAccess.serviceDisabled
                    ? vm.openLocationSettings
                    : vm.attachLocation,
                child: Text(
                  issue == LocationAccess.serviceDisabled
                      ? AppLanguage.t('Aktifkan', 'Turn On')
                      : AppLanguage.t('Ambil', 'Get'),
                ),
              ),
      ),
    );
  }
}

class _SubmissionList extends StatelessWidget {
  final PlacePhotoViewModel vm;

  const _SubmissionList({required this.vm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLanguage.t('Antrean Unggah', 'Upload Queue'),
          style: AppTextStyles.sectionTitle,
        ),
        const SizedBox(height: 4),
        Text(
          AppLanguage.t(
            'Endpoint unggah foto belum tersedia di backend; foto disimpan sementara di perangkat selama aplikasi berjalan.',
            'The upload endpoint is not available yet; photos are kept on the device while the app is running.',
          ),
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (vm.submissions.isEmpty)
          Text(
            AppLanguage.t('Belum ada foto.', 'No photos yet.'),
            style: AppTextStyles.body,
          )
        else
          for (final item in vm.submissions)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.image_outlined),
              title: Text(item.placeName),
              subtitle: Text(
                '${Formatters.shortDate(item.capturedAt)}'
                '${item.hasLocation ? ' · GPS' : ''}',
              ),
            ),
      ],
    );
  }
}
