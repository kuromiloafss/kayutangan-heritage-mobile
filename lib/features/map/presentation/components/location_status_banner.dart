import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../domain/repositories/user_location_repository.dart';
import '../viewmodels/map_view_model.dart';

/// Banner yang menjelaskan mengapa lokasi asli tidak dipakai (GPS mati,
/// izin ditolak, gagal mengambil lokasi) beserta aksi perbaikannya.
class LocationStatusBanner extends StatelessWidget {
  final MapViewModel vm;

  const LocationStatusBanner({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    if (!vm.isSimulatedLocation) return const SizedBox.shrink();

    final (
      String message,
      String action,
      VoidCallback onAction,
    ) = switch (vm.locationAccess) {
      LocationAccess.serviceDisabled => (
        AppLanguage.t(
          'GPS tidak aktif. Menampilkan posisi simulasi.',
          'GPS is off. Showing a simulated position.',
        ),
        AppLanguage.t('Aktifkan', 'Turn On'),
        () async {
          await vm.openLocationSettings();
          await vm.retryLocation();
        },
      ),
      LocationAccess.deniedForever => (
        AppLanguage.t(
          'Izin lokasi ditolak permanen. Menampilkan posisi simulasi.',
          'Location permission permanently denied. Showing a simulated position.',
        ),
        AppLanguage.t('Pengaturan', 'Settings'),
        () => vm.openAppSettings(),
      ),
      LocationAccess.denied => (
        AppLanguage.t(
          'Izin lokasi belum diberikan. Menampilkan posisi simulasi.',
          'Location permission not granted. Showing a simulated position.',
        ),
        AppLanguage.t('Izinkan', 'Allow'),
        () => vm.retryLocation(),
      ),
      _ => (
        AppLanguage.t(
          'Lokasi belum dapat diambil. Menampilkan posisi simulasi.',
          'Unable to get your location. Showing a simulated position.',
        ),
        AppLanguage.tr('retry'),
        () => vm.retryLocation(),
      ),
    };

    return Material(
      color: AppColors.warningSurface,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        child: Row(
          children: [
            const Icon(
              Icons.location_off_outlined,
              size: 18,
              color: AppColors.warning,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 11, color: AppColors.warning),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.warning,
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: onAction,
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}
