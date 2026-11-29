import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/components/app_emoji.dart';
import '../../../../core/components/app_network_image.dart';
import '../../../../core/components/place_action_buttons.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/services/map_tiles.dart';
import '../../../category/domain/entities/place.dart';
import '../../../category/presentation/components/operational_hours.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/rekomendasi_terdekat.dart';
import '../../domain/repositories/user_location_repository.dart' show LocationAccess;
import '../../domain/usecases/ambil_rekomendasi_terdekat.dart';
import '../components/place_icons.dart';
import '../viewmodels/nearby_recommendation_view_model.dart';

/// Aksi yang dikembalikan ke halaman peta.
enum AksiRekomendasi { tampilkanDiPeta, petunjukArah }

/// Palet Rekomendasi AI — HANYA hijau, divariasikan menurut hierarki visual:
/// hijau tua (judul & elemen utama) → hijau medium (tombol/interaktif) →
/// hijau muda (latar kartu) → hijau sangat muda (section/highlight) →
/// hijau transparan (elemen pendukung). Pasangan teks/latar >= 4.5:1.
class RekomendasiColors {
  const RekomendasiColors._();

  /// Hijau tua: judul, teks penting, header.
  static const tua = Color(0xFF2E3D22);
  static const tuaGelap = Color(0xFF1F2B16);

  /// Hijau medium: tombol & elemen interaktif (teks putih di atasnya).
  static const medium = Color(0xFF4F6B35);

  /// Hijau muda: latar kartu tempat & kartu lokasi.
  static const muda = Color(0xFFF1F6EB);
  static const garis = Color(0xFFD5E2C7);

  /// Hijau sangat muda: section/highlight (alasan AI).
  static const sangatMuda = Color(0xFFF8FBF4);

  /// Chip kategori & jarak (tingkat hijau berbeda agar tidak monoton).
  static const chipKategori = Color(0xFFDDE9CF);
  static const chipJarak = Color(0x2E4F6B35); // hijau medium transparan 18%

  /// Alasan dari AI (highlight) vs berbasis data (pendukung, transparan).
  static const alasanAi = Color(0xFFE6F0DA);
  static const alasanData = Color(0x1A2E3D22); // hijau tua transparan 10%

  /// Teks sekunder bernuansa hijau.
  static const teksSekunder = Color(0xFF475A37);
}

typedef HasilAksiRekomendasi = ({AksiRekomendasi aksi, Place place});

/// Isi halaman Rekomendasi AI Terdekat. Tombol Tampilkan di Maps /
/// Petunjuk Arah menutup halaman dengan [HasilAksiRekomendasi].
class NearbyRecommendationView extends StatefulWidget {
  const NearbyRecommendationView({super.key});

  @override
  State<NearbyRecommendationView> createState() => _NearbyRecommendationViewState();
}

class _NearbyRecommendationViewState extends State<NearbyRecommendationView> with AutomaticKeepAliveClientMixin {
  late final NearbyRecommendationViewModel _vm = context.deps.createNearbyRecommendationViewModel();
  final _preferensiController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Izin lokasi diminta lewat dialog sistem saat GPS dipakai.
    WidgetsBinding.instance.addPostFrameCallback((_) => _vm.gunakanGps());
  }

  @override
  void dispose() {
    _preferensiController.dispose();
    _vm.dispose();
    super.dispose();
  }

  String _radiusLabel(int meter) => meter < 1000 ? '$meter m' : '${(meter / 1000).toStringAsFixed(meter % 1000 == 0 ? 0 : 1)} km';

  // Tetap hidup saat berpindah tab (hasil & lokasi tidak hilang).
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          if (_vm.modePilihManual) return _ManualPicker(vm: _vm);
          return ListView(
            key: const ValueKey('halaman-rekomendasi'),
            padding: const EdgeInsets.all(16),
            children: [
              const _AiHeader(),
              const SizedBox(height: 12),
              _LocationCard(vm: _vm),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _preferensiController,
                      maxLength: 200,
                      onChanged: _vm.setPreferensi,
                      onSubmitted: (_) => _vm.muatRekomendasi(),
                      decoration: InputDecoration(
                        isDense: true,
                        counterText: '',
                        hintText: AppLanguage.t('Preferensi (opsional), mis. kopi', 'Preference (optional), e.g. coffee'),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: _vm.radius,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final r in AmbilRekomendasiTerdekat.radiusPilihan)
                        DropdownMenuItem(value: r, child: Text(_radiusLabel(r), style: const TextStyle(fontSize: 13))),
                    ],
                    onChanged: (value) => value == null ? null : _vm.setRadius(value),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const ValueKey('btn-cari-rekomendasi'),
                style: FilledButton.styleFrom(
                  backgroundColor: RekomendasiColors.medium,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(PlaceActionButton.height),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlaceActionButton.radius)),
                ),
                onPressed: _vm.lokasi == null || _vm.memuat ? null : _vm.muatRekomendasi,
                icon: const Icon(Icons.auto_awesome),
                label: Text(AppLanguage.t('Cari Rekomendasi', 'Get Recommendations')),
              ),
              const SizedBox(height: 16),
              _Results(vm: _vm),
            ],
          );
        },
    );
  }
}

/// Judul halaman: identitas fitur AI (indigo + aksen emas).
class _AiHeader extends StatelessWidget {
  const _AiHeader();

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('judul-rekomendasi-ai'),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [RekomendasiColors.tuaGelap, RekomendasiColors.medium]),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const Icon(Icons.auto_awesome, color: Color(0xFFCFE3B8), size: 26),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLanguage.t('Rekomendasi AI Terdekat', 'Nearby AI Picks'),
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                AppLanguage.t('Tempat di sekitarmu, dipilih dari data resmi Kayutangan.', 'Places around you, picked from official Kayutangan data.'),
                style: const TextStyle(color: Color(0xFFE4EFD8), fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Kartu putih netral (tanpa rona warna tema).
class _NeutralCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;

  /// Key dipasang pada `Card` itu sendiri (dipakai test & semantik daftar).
  final Key? cardKey;

  const _NeutralCard({this.cardKey, required this.child, this.margin});

  @override
  Widget build(BuildContext context) => Card(
    key: cardKey,
    margin: margin,
    elevation: 0,
    color: RekomendasiColors.muda,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: RekomendasiColors.garis),
    ),
    child: child,
  );
}

/// Label kecil bertema (kategori / jarak).
class _InfoChip extends StatelessWidget {
  /// Ikon (atau emoji khusus untuk kategori tempat).
  final Widget leading;
  final String text;
  final Color color;
  final Color background;

  const _InfoChip({super.key, required this.leading, required this.text, required this.color, required this.background});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        leading,
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
          ),
        ),
      ],
    ),
  );
}

/// Tombol sekunder hijau (kartu lokasi).
final ButtonStyle _tombolSekunder = OutlinedButton.styleFrom(
  foregroundColor: RekomendasiColors.tua,
  side: const BorderSide(color: RekomendasiColors.medium),
  backgroundColor: Colors.white,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlaceActionButton.radius)),
);

class _LocationCard extends StatelessWidget {
  final NearbyRecommendationViewModel vm;

  const _LocationCard({required this.vm});

  @override
  Widget build(BuildContext context) {
    final lokasi = vm.lokasi;
    String status;
    if (vm.memintaLokasi) {
      status = AppLanguage.t('Meminta izin & mengambil lokasi...', 'Requesting location...');
    } else if (lokasi != null) {
      status = vm.sumber == SumberLokasi.gps
          ? AppLanguage.t('Memakai lokasi GPS Anda.', 'Using your GPS location.')
          : AppLanguage.t('Memakai lokasi yang Anda pilih di peta.', 'Using the location you picked.');
    } else if (vm.akses == LocationAccess.denied || vm.akses == LocationAccess.deniedForever) {
      status = AppLanguage.t('Izin lokasi ditolak. Pilih lokasi secara manual di peta.', 'Location permission denied. Pick a location on the map.');
    } else if (vm.akses == LocationAccess.serviceDisabled) {
      status = AppLanguage.t('GPS tidak aktif. Aktifkan GPS atau pilih lokasi di peta.', 'GPS is off. Turn it on or pick on the map.');
    } else if (vm.gpsGagal) {
      status = AppLanguage.t('Lokasi GPS tidak tersedia. Pilih lokasi di peta.', 'GPS location unavailable. Pick on the map.');
    } else {
      status = AppLanguage.t('Lokasi belum ditentukan.', 'Location not set.');
    }
    return _NeutralCard(
      cardKey: const ValueKey('kartu-lokasi-rekomendasi'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(lokasi != null ? Icons.my_location : Icons.location_disabled, color: RekomendasiColors.medium),
                const SizedBox(width: 8),
                Expanded(child: Text(status, style: const TextStyle(fontSize: 13))),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              AppLanguage.t('Lokasi hanya dipakai untuk pencarian ini dan tidak disimpan.', 'Location is used only for this search and is not stored.'),
              style: const TextStyle(fontSize: 11, color: RekomendasiColors.teksSekunder),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  style: _tombolSekunder,
                  onPressed: vm.memintaLokasi ? null : vm.gunakanGps,
                  icon: const Icon(Icons.gps_fixed, size: 16),
                  label: Text(AppLanguage.t('Gunakan GPS', 'Use GPS')),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('pilih-lokasi-manual'),
                  style: _tombolSekunder,
                  onPressed: vm.mulaiPilihManual,
                  icon: const Icon(Icons.edit_location_alt_outlined, size: 16),
                  label: Text(AppLanguage.t('Pilih di peta', 'Pick on map')),
                ),
                if (vm.akses == LocationAccess.deniedForever)
                  TextButton(onPressed: vm.bukaPengaturanAplikasi, child: Text(AppLanguage.t('Buka pengaturan', 'Open settings'))),
                if (vm.akses == LocationAccess.serviceDisabled)
                  TextButton(onPressed: vm.bukaPengaturanLokasi, child: Text(AppLanguage.t('Aktifkan GPS', 'Turn on GPS'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pilih lokasi manual: ketuk peta, lalu Gunakan atau Batal.
class _ManualPicker extends StatelessWidget {
  final NearbyRecommendationViewModel vm;

  const _ManualPicker({required this.vm});

  static const _pusat = LatLng(-7.9830, 112.6315);

  @override
  Widget build(BuildContext context) {
    final draft = vm.draftManual;
    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: draft == null ? _pusat : LatLng(draft.latitude, draft.longitude),
            initialZoom: 16.5,
            minZoom: 13,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
            onTap: (_, latLng) => vm.setDraftManual(GeoPoint(latitude: latLng.latitude, longitude: latLng.longitude)),
          ),
          children: [
            TileLayer(urlTemplate: MapTiles.tileUrl, userAgentPackageName: MapTiles.userAgentPackage, maxZoom: 19),
            if (draft != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(draft.latitude, draft.longitude),
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: const Icon(Icons.location_on_rounded, size: 44, color: RekomendasiColors.tua),
                  ),
                ],
              ),
            const SimpleAttributionWidget(source: Text(MapTiles.attribution), alignment: Alignment.bottomLeft),
          ],
        ),
        Positioned(
          left: 16,
          right: 16,
          top: 12,
          child: Material(
            elevation: 3,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                draft == null
                    ? AppLanguage.t('Ketuk peta untuk memilih lokasi Anda.', 'Tap the map to pick your location.')
                    : AppLanguage.t('Lokasi dipilih: ${draft.latitude.toStringAsFixed(5)}, ${draft.longitude.toStringAsFixed(5)}', 'Picked: ${draft.latitude.toStringAsFixed(5)}, ${draft.longitude.toStringAsFixed(5)}'),
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 40,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('batal-pilih-lokasi'),
                  style: OutlinedButton.styleFrom(backgroundColor: Colors.white),
                  onPressed: vm.batalPilihManual,
                  child: Text(AppLanguage.t('Batal', 'Cancel')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: draft == null ? null : vm.konfirmasiManual,
                  child: Text(AppLanguage.t('Gunakan lokasi ini', 'Use this location')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  final NearbyRecommendationViewModel vm;

  const _Results({required this.vm});

  @override
  Widget build(BuildContext context) {
    if (vm.memuat) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const CircularProgressIndicator(color: RekomendasiColors.medium),
            const SizedBox(height: 12),
            Text(AppLanguage.t('AI sedang memilih tempat terdekat...', 'AI is picking nearby places...'), style: const TextStyle(fontSize: 12)),
          ],
        ),
      );
    }
    if (vm.error != null) {
      return Column(
        children: [
          Text(vm.error!, textAlign: TextAlign.center, style: const TextStyle(color: RekomendasiColors.tua, fontWeight: FontWeight.w600)),
          TextButton(onPressed: vm.muatRekomendasi, child: Text(AppLanguage.t('Coba lagi', 'Retry'))),
        ],
      );
    }
    final hasil = vm.hasil;
    if (hasil == null) {
      return Text(
        vm.lokasi == null
            ? AppLanguage.t('Tentukan lokasi untuk melihat rekomendasi.', 'Set a location to see recommendations.')
            : AppLanguage.t('Tekan Cari Rekomendasi.', 'Tap Get Recommendations.'),
        style: const TextStyle(fontSize: 12, color: RekomendasiColors.teksSekunder),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${hasil.pesan} ${hasil.dariAi ? AppLanguage.t('(dipilih AI)', '(AI picks)') : AppLanguage.t('(berdasarkan data)', '(data based)')}',
          key: const ValueKey('pesan-rekomendasi'),
          style: const TextStyle(fontSize: 12, color: RekomendasiColors.teksSekunder),
        ),
        const SizedBox(height: 8),
        if (hasil.items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(AppLanguage.t('Belum ada tempat yang cocok di sekitar Anda.', 'No suitable places near you yet.')),
          ),
        for (final item in hasil.items) _RecommendationCard(item: item),
      ],
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final ItemRekomendasi item;

  const _RecommendationCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final place = item.place;
    final status = place.statusOperasional;
    final punyaKoordinat = place.latitude != null && place.longitude != null;
    return _NeutralCard(
      cardKey: ValueKey('rekomendasi-${place.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppNetworkImage(
                  source: place.imagePath,
                  isNetwork: place.isNetwork,
                  width: 76,
                  height: 76,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.title,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: RekomendasiColors.tua),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _InfoChip(
                            key: ValueKey('kategori-${place.id}'),
                            // Kategori tempat: emoji kategori.
                            leading: AppEmoji(PlaceIcons.emoji(place), size: 13),
                            text: place.categoryName,
                            color: RekomendasiColors.tua,
                            background: RekomendasiColors.chipKategori,
                          ),
                          _InfoChip(
                            key: ValueKey('jarak-${place.id}'),
                            leading: const Icon(Icons.near_me_outlined, size: 12, color: RekomendasiColors.tua),
                            text: item.jarakTeks,
                            color: RekomendasiColors.tua,
                            background: RekomendasiColors.chipJarak,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (status != null)
                        Row(
                          children: [
                            OperationalStatusBadge(status: status, compact: true),
                            const SizedBox(width: 6),
                            Expanded(child: Text(status.keterangan, style: const TextStyle(fontSize: 11), maxLines: 2)),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Alasan: highlight hijau bila dari AI, hijau transparan bila berbasis data.
            Container(
              key: ValueKey('alasan-${place.id}'),
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: item.alasanDariAi ? RekomendasiColors.alasanAi : RekomendasiColors.alasanData,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item.alasanDariAi ? Icons.auto_awesome : Icons.info_outline,
                    size: 14,
                    color: item.alasanDariAi ? RekomendasiColors.medium : RekomendasiColors.teksSekunder,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.alasan,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: item.alasanDariAi ? RekomendasiColors.tuaGelap : RekomendasiColors.tua,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Satu standar tombol (sama dengan detail tempat).
            PlaceActionBar(
              actions: {
                PlaceAction.detail: () => Navigator.pushNamed(
                  context,
                  AppRoutes.placeDetail,
                  arguments: PlaceDetailArgs(placeId: place.id, categoryTitle: place.categoryName),
                ),
                PlaceAction.showOnMap: punyaKoordinat
                    ? () => Navigator.pop<HasilAksiRekomendasi>(context, (aksi: AksiRekomendasi.tampilkanDiPeta, place: place))
                    : null,
                PlaceAction.directions: punyaKoordinat
                    ? () => Navigator.pop<HasilAksiRekomendasi>(context, (aksi: AksiRekomendasi.petunjukArah, place: place))
                    : null,
              },
            ),
          ],
        ),
      ),
    );
  }
}
