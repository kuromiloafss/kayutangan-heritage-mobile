import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/services/map_tiles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../viewmodels/map_access_view_model.dart';

/// Locked State fitur Maps: peta tetap terlihat (blur) di belakang overlay
/// "Buka Fitur Maps". Pratinjau HANYA berisi tile peta — tanpa marker, detail
/// lokasi, pencarian, atau rute — dan tidak bisa disentuh. Data peta yang
/// dibatasi juga ditolak backend (403) untuk pengguna tanpa tiket valid.
class MapLockedView extends StatelessWidget {
  final MapAccessViewModel vm;
  final VoidCallback onBuyTicket;

  /// Kembali ke halaman sebelumnya.
  final VoidCallback onClose;

  /// false di test / perangkat yang tidak perlu memuat tile.
  final bool showMapPreview;

  static const _kayutangan = LatLng(-7.9826, 112.6308);

  const MapLockedView({
    super.key,
    required this.vm,
    required this.onBuyTicket,
    required this.onClose,
    this.showMapPreview = true,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: const Key('peta-terkunci'),
      fit: StackFit.expand,
      children: [
        // 1. Pratinjau peta (blur, tidak interaktif). RepaintBoundary + blur
        //    statis agar tidak berat (tidak ada animasi di bawah filter).
        if (showMapPreview)
          RepaintBoundary(
            child: AbsorbPointer(
              child: ImageFiltered(
                key: const Key('peta-blur'),
                imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: FlutterMap(
                  options: const MapOptions(
                    initialCenter: _kayutangan,
                    initialZoom: 16.5,
                    interactionOptions: InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: MapTiles.tileUrl,
                      userAgentPackageName: MapTiles.userAgentPackage,
                      keepBuffer: 0,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          const ColoredBox(color: AppColors.primarySurfaceAlt),
        // 2. Lapisan gelap agar kartu terbaca.
        ColoredBox(color: Colors.black.withValues(alpha: 0.35)),
        // 3. Kartu Locked State.
        SafeArea(
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: IconButton.filled(
                    key: const Key('btn-tutup-peta-terkunci'),
                    tooltip: AppLanguage.t('Kembali', 'Back'),
                    style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.textPrimary),
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 64, AppSpacing.xl, AppSpacing.xl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: ListenableBuilder(listenable: vm, builder: (context, _) => _card(context)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context) {
    final next = vm.access?.nextTicketDate;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(color: AppColors.primarySurfaceAlt, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const Icon(Icons.lock_outline_rounded, size: 38, color: AppColors.primaryDark, semanticLabel: 'Terkunci'),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            AppLanguage.t('Buka Fitur Maps', 'Unlock Maps'),
            textAlign: TextAlign.center,
            style: AppTextStyles.heading,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppLanguage.t(
              'Beli tiket terlebih dahulu untuk membuka fitur Maps dan menjelajahi lokasi wisata.',
              'Buy a ticket first to unlock Maps and explore the tourist spots.',
            ),
            textAlign: TextAlign.center,
            style: AppTextStyles.body,
          ),
          if (next != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              AppLanguage.t(
                'Tiketmu berlaku pada ${Formatters.date(next)}. Maps terbuka pada tanggal kunjungan tersebut.',
                'Your ticket is valid on ${Formatters.date(next)}. Maps opens on that visit date.',
              ),
              key: const Key('info-tiket-berikutnya'),
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(color: AppColors.primaryDark, height: 1.4),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            key: const Key('btn-beli-tiket-peta'),
            text: AppLanguage.t('Beli Tiket', 'Buy Ticket'),
            icon: Icons.confirmation_num_outlined,
            onPressed: onBuyTicket,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            key: const Key('btn-cek-akses-lagi'),
            onPressed: vm.isChecking ? null : vm.refresh,
            child: Text(
              vm.isChecking
                  ? AppLanguage.t('Memeriksa tiket...', 'Checking your ticket...')
                  : AppLanguage.t('Sudah beli? Cek lagi', 'Already bought? Check again'),
            ),
          ),
        ],
      ),
    );
  }
}
