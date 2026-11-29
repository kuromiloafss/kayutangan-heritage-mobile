import 'package:flutter/material.dart';

import '../../../../core/components/app_network_image.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../../category/domain/entities/place.dart';
import '../../../category/presentation/components/operational_hours.dart';
import '../../domain/entities/pencarian.dart';
import '../viewmodels/map_view_model.dart';

/// Daftar hasil pencarian peta. Tempat wisata resmi Kayutangan (database)
/// tampil lebih dulu; lokasi umum (Geoapify) dipisah di bawah "Lokasi lain".
class SearchResultsPanel extends StatelessWidget {
  final MapViewModel vm;
  final ValueChanged<Place> onSelectPlace;
  final ValueChanged<LokasiEksternal> onSelectLocation;

  const SearchResultsPanel({
    super.key,
    required this.vm,
    required this.onSelectPlace,
    required this.onSelectLocation,
  });

  @override
  Widget build(BuildContext context) {
    final result = vm.searchResult;
    final query = vm.searchQuery.trim();
    Widget body;
    if (query.length < 2) {
      body = _message(AppLanguage.t('Ketik minimal 2 huruf untuk mencari.', 'Type at least 2 letters.'));
    } else if (vm.isSearching && result?.query != query) {
      body = const Padding(
        key: ValueKey('pencarian-loading'),
        padding: EdgeInsets.all(18),
        child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))),
      );
    } else if (vm.searchError != null) {
      body = Padding(
        key: const ValueKey('pencarian-error'),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFB4232F), size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(vm.searchError!, style: const TextStyle(fontSize: 12))),
            TextButton(onPressed: vm.retrySearch, child: Text(AppLanguage.t('Coba lagi', 'Retry'))),
          ],
        ),
      );
    } else if (result == null || result.kosong) {
      body = _message(
        AppLanguage.t('Tidak ada hasil untuk "$query".', 'No results for "$query".'),
        key: const ValueKey('pencarian-kosong'),
      );
    } else {
      body = ListView(
        key: const ValueKey('pencarian-hasil'),
        padding: const EdgeInsets.symmetric(vertical: 6),
        shrinkWrap: true,
        children: [
          if (result.tempat.isNotEmpty) ...[
            _header(AppLanguage.t('Tempat Wisata Kayutangan', 'Kayutangan Attractions'), Icons.verified_rounded),
            for (final place in result.tempat) _PlaceResult(place: place, onTap: () => onSelectPlace(place)),
          ],
          if (result.lokasiLain.isNotEmpty) ...[
            _header(AppLanguage.t('Lokasi lain (bukan tempat resmi)', 'Other locations (not official)'), Icons.public_rounded),
            for (final lokasi in result.lokasiLain)
              ListTile(
                dense: true,
                leading: const CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFFFFEDE5),
                  child: Icon(Icons.location_on_outlined, color: Color(0xFFD9480F), size: 20),
                ),
                title: Text(lokasi.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                subtitle: lokasi.alamat == null
                    ? null
                    : Text(lokasi.alamat!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                onTap: () => onSelectLocation(lokasi),
              ),
          ],
          if (result.eksternalError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                AppLanguage.t('Lokasi umum tidak dapat dicari saat ini.', 'Other locations are unavailable right now.'),
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ),
        ],
      );
    }

    return Material(
      key: const ValueKey('panel-hasil-pencarian'),
      elevation: 6,
      borderRadius: BorderRadius.circular(16),
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: AnimatedSwitcher(duration: const Duration(milliseconds: 150), child: body),
      ),
    );
  }

  Widget _message(String text, {Key? key}) => Padding(
    key: key,
    padding: const EdgeInsets.all(16),
    child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
  );

  Widget _header(String text, IconData icon) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Row(
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
      ],
    ),
  );
}

class _PlaceResult extends StatelessWidget {
  final Place place;
  final VoidCallback onTap;

  const _PlaceResult({required this.place, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = place.statusOperasional;
    final info = place.initialRating > 0
        ? '★ ${place.initialRating.toStringAsFixed(1)}'
        : place.description.split('\n').first;
    return ListTile(
      key: ValueKey('hasil-tempat-${place.id}'),
      dense: true,
      leading: AppNetworkImage(
        source: place.imagePath,
        isNetwork: place.isNetwork,
        width: 44,
        height: 44,
        borderRadius: BorderRadius.circular(10),
      ),
      title: Text(place.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle: Text(
        '${place.categoryName} · $info',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11),
      ),
      trailing: status == null ? null : OperationalStatusBadge(status: status, compact: true),
      onTap: onTap,
    );
  }
}
