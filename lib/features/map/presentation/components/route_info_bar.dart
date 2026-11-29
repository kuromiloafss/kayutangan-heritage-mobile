import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../domain/entities/rute_jalan.dart';
import '../viewmodels/map_view_model.dart';

/// Info rute mengikuti jalan: pilihan moda, jarak & estimasi waktu dari
/// Routing API, status memuat, dan pesan error. Tampil saat ada rute aktif.
class RouteInfoBar extends StatelessWidget {
  final MapViewModel vm;
  final VoidCallback onClose;

  const RouteInfoBar({super.key, required this.vm, required this.onClose});

  static String formatDistance(int meters) =>
      meters >= 1000 ? '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km' : '$meters m';

  static String formatDuration(int seconds) {
    final minutes = (seconds / 60).round();
    if (minutes < 1) return '< 1 mnt';
    if (minutes < 60) return '$minutes mnt';
    return '${minutes ~/ 60} j ${minutes % 60} mnt';
  }

  @override
  Widget build(BuildContext context) {
    if (!vm.hasActiveRoute) return const SizedBox.shrink();
    final route = vm.roadRoute;
    final error = vm.routingError;

    final Widget status;
    if (vm.isRouting) {
      status = Row(
        key: const ValueKey('route-loading'),
        children: [
          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 8),
          Text(AppLanguage.t('Mencari rute jalan...', 'Finding road route...'), style: const TextStyle(fontSize: 12)),
        ],
      );
    } else if (error != null) {
      status = Row(
        key: const ValueKey('route-error'),
        children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: Colors.redAccent),
          const SizedBox(width: 6),
          Expanded(
            child: Text(error, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.redAccent)),
          ),
          TextButton(onPressed: vm.retryRoute, child: Text(AppLanguage.t('Coba lagi', 'Retry'))),
        ],
      );
    } else if (route != null) {
      status = Text(
        '${formatDistance(route.distanceMeters)} • ${formatDuration(route.durationSeconds)}',
        key: const ValueKey('route-summary'),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
      );
    } else {
      status = const SizedBox.shrink();
    }

    return Material(
      color: Colors.white,
      elevation: 4,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
        child: Row(
          children: [
            SegmentedButton<ModeRute>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                ButtonSegment(
                  value: ModeRute.jalan,
                  icon: const Icon(Icons.directions_walk_rounded, size: 18),
                  tooltip: AppLanguage.t('Jalan kaki', 'Walking'),
                ),
                ButtonSegment(
                  value: ModeRute.kendaraan,
                  icon: const Icon(Icons.directions_car_rounded, size: 18),
                  tooltip: AppLanguage.t('Kendaraan', 'Driving'),
                ),
              ],
              selected: {vm.travelMode},
              onSelectionChanged: (value) => vm.setTravelMode(value.first),
            ),
            const SizedBox(width: 10),
            Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: status)),
            // Batal: hentikan petunjuk arah / pencarian rute yang berjalan.
            Tooltip(
              message: AppLanguage.t('Tutup rute', 'Close route'),
              child: TextButton(
                key: const ValueKey('batal-rute'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: const Color(0xFFB4232F),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: onClose,
                child: Text(AppLanguage.t('Batal', 'Cancel'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
