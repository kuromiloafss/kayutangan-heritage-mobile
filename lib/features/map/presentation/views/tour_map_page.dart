import 'package:flutter/material.dart';

import '../../../../core/components/state_views.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../category/domain/entities/place.dart';
import '../../domain/entities/geo_point.dart';
import '../components/location_status_banner.dart';
import '../components/route_info_bar.dart';
import '../components/map_search_bar.dart';
import '../components/category_colors.dart';
import '../components/place_icons.dart';
import '../components/search_pin_card.dart';
import '../components/search_results_panel.dart';
import '../components/selected_place_card.dart';
import '../components/tour_map_canvas.dart';
import '../viewmodels/map_view_model.dart';
import 'nearby_recommendation_page.dart';
import 'nearby_recommendation_view.dart';

/// Tab Peta Wisata.
class TourMapPage extends StatefulWidget {
  const TourMapPage({super.key});

  @override
  State<TourMapPage> createState() => _TourMapPageState();
}

class _TourMapPageState extends State<TourMapPage> with WidgetsBindingObserver {
  late final MapViewModel _vm = context.deps.mapViewModel;
  TourMapController? _mapController;
  String? _lastFocusedPlaceId;
  Object? _lastFittedRoute;
  int _lastCameraVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _vm.addListener(_followGuidedPlace);
    _vm.addListener(_followRoadRoute);
    _vm.addListener(_followCameraTarget);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Selalu ambil data terbaru saat peta dibuka (perubahan dari admin web).
      await _vm.ambilDataPeta(force: true);
      if (mounted) _vm.startLocationTracking();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _vm.removeListener(_followGuidedPlace);
    _vm.removeListener(_followRoadRoute);
    _vm.removeListener(_followCameraTarget);
    // GPS hanya aktif selama tab peta terlihat.
    _vm.stopLocationTracking();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Hentikan GPS saat aplikasi di background untuk menghemat baterai.
    if (state == AppLifecycleState.paused) {
      _vm.stopLocationTracking();
    } else if (state == AppLifecycleState.resumed) {
      _vm.startLocationTracking();
      _vm.ambilDataPeta(force: true);
    }
  }

  /// Pindahkan kamera ketika tempat yang dipandu berubah (misal dari
  /// tombol "Buka Rute Lokasi" di halaman detail).
  void _followGuidedPlace() {
    final place = _vm.selectedPlace;
    if (!_vm.isRouteGuided || _vm.isRoutingToPin || place == null) return;
    if (place.id == _lastFocusedPlaceId) return;
    _lastFocusedPlaceId = place.id;
    _moveToPlace(place);
  }

  /// Tampilkan seluruh geometri rute jalan saat hasil routing baru tiba.
  void _followRoadRoute() {
    final route = _vm.roadRoute;
    if (route == null || identical(route, _lastFittedRoute)) return;
    _lastFittedRoute = route;
    _mapController?.fitPoints(route.geometry);
  }

  /// Hasil pencarian dipilih → kamera ke koordinatnya.
  void _followCameraTarget() {
    final target = _vm.cameraTarget;
    if (target == null || _vm.cameraVersion == _lastCameraVersion) return;
    _lastCameraVersion = _vm.cameraVersion;
    _mapController?.moveTo(target, zoom: 18);
  }

  void _moveToPlace(Place place) {
    final latitude = place.latitude;
    final longitude = place.longitude;
    if (latitude == null || longitude == null) return;
    _mapController?.moveTo(GeoPoint(latitude: latitude, longitude: longitude));
  }

  void _onMapReady(TourMapController controller) {
    _mapController = controller;
    _lastFocusedPlaceId = null;
    _followGuidedPlace();
  }

  /// Entry point AI (ikon sama dengan AI Tour Guide sebelumnya): Rekomendasi
  /// AI Terdekat. Kembali ke peta dengan aksi terpilih.
  Future<void> _openNearbyRecommendation() async {
    final result = await NearbyRecommendationPage.open(context);
    if (result == null || !mounted) return;
    _vm.selectSearchPlace(result.place);
    if (result.aksi == AksiRekomendasi.petunjukArah) {
      final place = _vm.selectedPlace;
      if (place != null) _vm.startGuidedRoute(place);
    }
  }

  List<TourMapMarker> _buildMarkers() {
    final selectedId = _vm.selectedPlace?.id;
    final colors = _vm.categoryColors;
    return [
      for (final place in _vm.filteredPlaces)
        if (place.latitude != null && place.longitude != null)
          TourMapMarker(
            id: place.id,
            point: GeoPoint(
              latitude: place.latitude!,
              longitude: place.longitude!,
            ),
            icon: PlaceIcons.marker(place),
            emoji: PlaceIcons.emoji(place, categoryEmoji: _vm.categoryEmoji(place.categoryKey)),
            // Warna dari mapping kategori terpusat (sama dengan filter/legenda).
            color: colors[place.categoryKey] ?? CategoryColors.fallback(place.categoryKey),
            selected: place.id == selectedId,
            title: place.title,
            onTap: () {
              _vm.selectPlace(place);
              _moveToPlace(place);
            },
          ),
    ];
  }

  Widget _mapButton({required String tooltip, required IconData icon, required VoidCallback? onPressed, required String heroTag, Widget? child}) {
    return FloatingActionButton.small(
      heroTag: heroTag,
      tooltip: tooltip,
      backgroundColor: Colors.white,
      onPressed: onPressed,
      child: child ?? Icon(icon, color: AppColors.primary),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          final route = _vm.route;
          if (route == null) {
            return _vm.hasError
                ? ErrorStateView(
                    message: _vm.errorMessage ?? '',
                    onRetry: () => _vm.ambilDataPeta(force: true),
                  )
                : const LoadingStateView();
          }
          final selectedPlace = _vm.selectedPlace;
          final pin = _vm.searchPin;
          final hasBottomCard = pin != null || selectedPlace != null;
          final pin2 = pin == null ? null : TourMapPin(point: pin.point, title: pin.nama);

          return Stack(
            children: [
              TourMapCanvas(
                center: route.mapCenter,
                userPosition: _vm.userPosition,
                userLabel: AppLanguage.tr('you_are_here'),
                markers: _buildMarkers(),
                // Geometri jalan dari Routing API (bukan garis lurus).
                routePoints: _vm.roadRoutePoints,
                searchPin: pin2,
                onMapReady: _onMapReady,
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MapSearchBar(vm: _vm),
                      if (_vm.isSearchPanelOpen) ...[
                        const SizedBox(height: 6),
                        SearchResultsPanel(
                          vm: _vm,
                          onSelectPlace: (place) {
                            FocusScope.of(context).unfocus();
                            _vm.selectSearchPlace(place);
                          },
                          onSelectLocation: (lokasi) {
                            FocusScope.of(context).unfocus();
                            _vm.selectExternalLocation(lokasi);
                          },
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        LocationStatusBanner(vm: _vm),
                        if (_vm.hasActiveRoute) ...[
                          const SizedBox(height: 8),
                          RouteInfoBar(vm: _vm, onClose: _vm.cancelRoute),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 16,
                bottom: hasBottomCard ? 140 : 30,
                child: Column(
                  children: [
                    FloatingActionButton.extended(
                      heroTag: 'ai_btn',
                      tooltip: AppLanguage.t('Rekomendasi AI tempat terdekat', 'Nearby AI recommendations'),
                      backgroundColor: AppColors.primaryDarker,
                      onPressed: _openNearbyRecommendation,
                      icon: const Icon(
                        Icons.auto_awesome,
                        color: AppColors.accentGold,
                        size: 20,
                      ),
                      label: Text(
                        AppLanguage.tr('ask_ai'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _mapButton(
                      heroTag: 'zoom_in_btn',
                      tooltip: AppLanguage.t('Perbesar', 'Zoom in'),
                      icon: Icons.add_rounded,
                      onPressed: () => _mapController?.zoomBy(1),
                    ),
                    const SizedBox(height: 6),
                    _mapButton(
                      heroTag: 'zoom_out_btn',
                      tooltip: AppLanguage.t('Perkecil', 'Zoom out'),
                      icon: Icons.remove_rounded,
                      onPressed: () => _mapController?.zoomBy(-1),
                    ),
                    const SizedBox(height: 10),
                    _mapButton(
                      heroTag: 'refresh_btn',
                      tooltip: AppLanguage.t('Muat ulang peta', 'Refresh map'),
                      icon: Icons.refresh_rounded,
                      onPressed: _vm.isRefreshing
                          ? null
                          : () => _vm.ambilDataPeta(force: true),
                      child: _vm.isRefreshing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                    ),
                    const SizedBox(height: 10),
                    _mapButton(
                      heroTag: 'gps_btn',
                      tooltip: AppLanguage.t('Posisi saya', 'My location'),
                      icon: Icons.my_location_rounded,
                      onPressed: () {
                        final position = _vm.userPosition;
                        if (position != null) _mapController?.moveTo(position);
                      },
                    ),
                  ],
                ),
              ),
              if (pin != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: SearchPinCard(
                    lokasi: pin,
                    routing: _vm.isRoutingToPin,
                    onRoute: _vm.startRouteToSearchPin,
                    onCancel: _vm.clearSearchPin,
                  ),
                )
              else if (selectedPlace != null)
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 24,
                  child: SelectedPlaceCard(
                    place: selectedPlace,
                    emoji: PlaceIcons.emoji(selectedPlace, categoryEmoji: _vm.categoryEmoji(selectedPlace.categoryKey)),
                    distanceMeters: _vm.calculateDistance(selectedPlace),
                    onRoute: () => _vm.startGuidedRoute(selectedPlace),
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.placeDetail,
                      arguments: PlaceDetailArgs(
                        placeId: selectedPlace.id,
                        categoryTitle: selectedPlace.categoryName,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
