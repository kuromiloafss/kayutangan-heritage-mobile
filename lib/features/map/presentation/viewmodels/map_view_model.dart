import 'dart:async';
import 'dart:ui' show Color;

import '../../../../core/error/error_mapper.dart';
import '../../../../core/presentation/base_view_model.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../category/domain/entities/kategori.dart';
import '../../../category/domain/entities/place.dart';
import '../../../category/domain/usecases/ambil_kategori.dart';
import '../components/category_colors.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/pencarian.dart';
import '../../domain/entities/rute_jalan.dart';
import '../../domain/entities/tour_route.dart';
import '../../domain/repositories/user_location_repository.dart'
    show LocationAccess;
import '../../domain/usecases/ambil_rute_tour.dart';
import '../../domain/usecases/ambil_titik_tour.dart';
import '../../domain/usecases/buka_pengaturan_lokasi.dart';
import '../../domain/usecases/cari_lokasi.dart';
import '../../domain/usecases/cari_rute_jalan.dart';
import '../../domain/usecases/cari_tempat.dart';
import '../../domain/usecases/hitung_jarak.dart';
import '../../domain/usecases/pantau_lokasi_pengguna.dart';
import '../../domain/usecases/periksa_akses_lokasi.dart';

/// State peta wisata: titik wisata & kategori dari backend, filter, pencarian
/// (tempat resmi + lokasi umum), posisi pengguna (GPS / simulasi), dan petunjuk
/// arah mengikuti jalan. Fitur AI ada di halaman Asisten AI. Hanya menyimpan
/// state dan memanggil use case.
class MapViewModel extends BaseViewModel {
  static const allCategoryKey = CariTempat.semuaKategori;

  /// Rute ke tempat dihitung ulang bila pengguna bergeser lebih dari ini.
  static const rerouteThresholdMeters = 40;

  final AmbilTitikTour _ambilTitikTour;
  final AmbilRuteTour _ambilRuteTour;
  final AmbilKategori _ambilKategori;
  final CariRuteJalan _cariRuteJalan;
  final HitungJarak _hitungJarak;
  final PeriksaAksesLokasi _periksaAksesLokasi;
  final PantauLokasiPengguna _pantauLokasiPengguna;
  final BukaPengaturanLokasi _bukaPengaturanLokasi;
  final CariTempat _cariTempat;
  final CariLokasi? _cariLokasi;
  final Duration simulationInterval;

  /// Jeda mengetik sebelum pencarian dikirim (tidak per karakter).
  final Duration searchDebounce;

  StreamSubscription<GeoPoint>? _positionSubscription;
  Timer? _simulationTimer;
  bool _isTracking = false;
  int _simulationStep = 0;
  bool _loaded = false;
  bool _isRefreshing = false;
  String? _pendingFocusPlaceId;
  bool _pendingFocusWithRoute = true;

  List<Place> _places = const [];
  List<Kategori> _categories = const [];
  TourRoute? _route;
  GeoPoint? _userPosition;
  Place? _selectedPlace;
  String _selectedCategoryKey = allCategoryKey;
  String _searchQuery = '';

  LocationAccess? _locationAccess;
  bool _isSimulatedLocation = false;
  bool _locationFailed = false;

  bool _isRouteGuided = false;

  // Pencarian
  bool _searchPanelOpen = false;
  bool _isSearching = false;
  HasilPencarian? _searchResult;
  String? _searchError;
  Timer? _searchTimer;
  int _searchRequest = 0;

  /// Lokasi umum terpilih dari hasil pencarian (marker sementara).
  LokasiEksternal? _searchPin;

  /// Petunjuk arah menuju [_searchPin] (bukan tempat terpilih).
  bool _routeToPin = false;

  /// Permintaan pindah kamera untuk View (versi naik = pindah lagi).
  GeoPoint? _cameraTarget;
  int _cameraVersion = 0;

  // Routing mengikuti jalan
  ModeRute _travelMode = ModeRute.jalan;
  RuteJalan? _roadRoute;
  bool _isRouting = false;
  String? _routingError;
  String? _routingKey;
  GeoPoint? _routingOrigin;
  int _routingRequest = 0;

  MapViewModel({
    required this._ambilTitikTour,
    required this._ambilRuteTour,
    required this._ambilKategori,
    required this._cariRuteJalan,
    required this._hitungJarak,
    required this._periksaAksesLokasi,
    required this._pantauLokasiPengguna,
    required this._bukaPengaturanLokasi,
    this._cariTempat = const CariTempat(),
    this._cariLokasi,
    this.simulationInterval = const Duration(seconds: 4),
    this.searchDebounce = const Duration(milliseconds: 350),
  });

  List<Place> get places => _places;
  TourRoute? get route => _route;
  GeoPoint? get userPosition => _userPosition;
  Place? get selectedPlace => _selectedPlace;
  String get selectedCategoryKey => _selectedCategoryKey;
  String get searchQuery => _searchQuery;
  LocationAccess? get locationAccess => _locationAccess;
  bool get isSimulatedLocation => _isSimulatedLocation;
  bool get locationFailed => _locationFailed;
  bool get isRouteGuided => _isRouteGuided;
  bool get isTracking => _isTracking;
  bool get isRefreshing => _isRefreshing;

  ModeRute get travelMode => _travelMode;
  RuteJalan? get roadRoute => _roadRoute;
  bool get isRouting => _isRouting;
  String? get routingError => _routingError;

  /// Geometri rute jalan yang sedang ditampilkan (kosong = tidak ada rute).
  List<GeoPoint> get roadRoutePoints => _roadRoute?.geometry ?? const [];

  /// Petunjuk arah aktif (ke tempat terpilih atau ke lokasi hasil pencarian).
  bool get hasActiveRoute => _isRouteGuided;

  bool get isSearchPanelOpen => _searchPanelOpen && _searchQuery.trim().isNotEmpty;
  bool get isSearching => _isSearching;
  HasilPencarian? get searchResult => _searchResult;
  String? get searchError => _searchError;
  LokasiEksternal? get searchPin => _searchPin;
  bool get isRoutingToPin => _isRouteGuided && _routeToPin;
  GeoPoint? get cameraTarget => _cameraTarget;
  int get cameraVersion => _cameraVersion;

  /// Kategori untuk filter peta: seluruh kategori dari backend (termasuk yang
  /// baru & belum punya tempat) + kategori dari tempat yang belum terdaftar.
  List<String> get categoryKeys {
    final keys = <String>{
      for (final kategori in _categories) kategori.id,
      for (final place in _places) place.categoryKey,
    };
    return [allCategoryKey, ...keys];
  }

  /// Warna tiap kategori (mapping terpusat, deterministik) — dipakai marker,
  /// filter, dan legenda agar selalu sama.
  Map<String, Color> get categoryColors =>
      CategoryColors.assign(categoryKeys.where((k) => k != allCategoryKey));

  Color categoryColor(String key) => categoryColors[key] ?? CategoryColors.fallback(key);

  /// Label filter kategori (nama dari backend, bukan kunci internal).
  String categoryLabel(String key) {
    for (final kategori in _categories) {
      if (kategori.id == key) return kategori.title;
    }
    for (final place in _places) {
      if (place.categoryKey == key) return place.categoryName;
    }
    return key;
  }

  /// Emoji kategori dari backend (null bila tidak ada).
  String? categoryEmoji(String key) {
    for (final kategori in _categories) {
      if (kategori.id == key) return kategori.emoji;
    }
    return null;
  }

  List<Place> get filteredPlaces => _cariTempat.execute(
    places: _places,
    categoryKey: _selectedCategoryKey,
    query: _searchQuery,
  );

  /// Memuat (atau memuat ulang) data peta dari sumber data: tempat dan
  /// kategori. Dipanggil setiap kali peta dibuka agar
  /// perubahan dari admin langsung terlihat.
  Future<void> ambilDataPeta({bool force = false}) async {
    if (_loaded && !force) return;
    if (_isRefreshing) return;
    _isRefreshing = true;
    final result = await runGuarded(() async {
      final places = await _ambilTitikTour.execute();
      final route = await _ambilRuteTour.execute();
      // Kategori opsional: kegagalan tidak menggagalkan peta.
      final categories = await _ambilKategori.execute().catchError((Object error) {
        AppLogger.error('Gagal memuat kategori peta', error);
        return <Kategori>[];
      });
      return (places: places, route: route, categories: categories);
    }, trackStatus: !_loaded);
    _isRefreshing = false;
    if (result != null) {
      _places = result.places;
      _route = result.route;
      _categories = [
        for (final kategori in result.categories)
          if (kategori.tampilDiBeranda) kategori,
      ];
      _userPosition ??= result.route.initialUserPosition;
      // Pertahankan pilihan berdasarkan ID (objek lama diganti data terbaru).
      _selectedPlace = _findPlace(_selectedPlace?.id) ?? (_places.isEmpty ? null : _places.first);
      if (!categoryKeys.contains(_selectedCategoryKey)) _selectedCategoryKey = allCategoryKey;
      _ensureSelectedPlaceIsVisible();
      _loaded = true;
      final pending = _pendingFocusPlaceId;
      final withRoute = _pendingFocusWithRoute;
      _pendingFocusPlaceId = null;
      if (pending != null) {
        focusPlace(pending, withRoute: withRoute);
        return;
      }
      _refreshRoadRoute(force: true);
    }
    notifyListeners();
  }

  /// Teks pencarian berubah: marker difilter langsung, hasil pencarian
  /// (tempat resmi + lokasi umum) diminta setelah jeda [searchDebounce].
  void setSearchQuery(String query) {
    _searchQuery = query;
    _searchPanelOpen = true;
    _ensureSelectedPlaceIsVisible();
    _searchTimer?.cancel();
    final q = query.trim();
    if (q.length < CariLokasi.minLength) {
      _searchRequest++;
      _isSearching = false;
      _searchResult = null;
      _searchError = null;
    } else {
      _isSearching = true;
      _searchError = null;
      _searchTimer = Timer(searchDebounce, () => unawaited(_jalankanPencarian(q)));
    }
    notifyListeners();
  }

  Future<void> _jalankanPencarian(String q) async {
    final request = ++_searchRequest;
    try {
      final result = _cariLokasi != null
          ? await _cariLokasi.execute(q)
          : HasilPencarian(query: q, tempat: _cariTempat.execute(places: _places, query: q));
      if (request != _searchRequest) return;
      _searchResult = result;
      _searchError = null;
    } catch (error) {
      if (request != _searchRequest) return;
      _searchResult = null;
      _searchError = ErrorMapper.toMessage(error);
    }
    _isSearching = false;
    notifyListeners();
  }

  Future<void> retrySearch() async {
    final q = _searchQuery.trim();
    if (q.length < CariLokasi.minLength) return;
    _isSearching = true;
    notifyListeners();
    await _jalankanPencarian(q);
  }

  /// Batal pencarian: kosongkan kata kunci & hasil, marker kembali semua.
  void cancelSearch() {
    _searchTimer?.cancel();
    _searchRequest++;
    _searchQuery = '';
    _searchPanelOpen = false;
    _isSearching = false;
    _searchResult = null;
    _searchError = null;
    _ensureSelectedPlaceIsVisible();
    notifyListeners();
  }

  /// Hasil pencarian tempat resmi dipilih: kamera ke tempat, detail tampil.
  void selectSearchPlace(Place place) {
    _closeSearchKeepingResult();
    _selectedCategoryKey = allCategoryKey;
    // Tempat dari hasil pencarian mungkin objek baru: pakai data peta bila ada.
    _selectedPlace = _findPlace(place.id) ?? place;
    if (!_places.any((p) => p.id == place.id) && place.latitude != null) {
      _places = [..._places, place];
    }
    _searchPin = null;
    if (_routeToPin) {
      _routeToPin = false;
      _isRouteGuided = false;
      _refreshRoadRoute();
    }
    _moveCamera(place.latitude, place.longitude);
    notifyListeners();
  }

  /// Lokasi umum dipilih: marker sementara + kamera ke lokasi.
  void selectExternalLocation(LokasiEksternal lokasi) {
    _closeSearchKeepingResult();
    _searchPin = lokasi;
    _moveCamera(lokasi.point.latitude, lokasi.point.longitude);
    notifyListeners();
  }

  /// Batal pada kartu lokasi umum: hapus marker sementara (& rutenya).
  void clearSearchPin() {
    _searchPin = null;
    if (_routeToPin) {
      _routeToPin = false;
      _isRouteGuided = false;
      _refreshRoadRoute();
    }
    notifyListeners();
  }

  /// Petunjuk arah ke lokasi umum hasil pencarian.
  void startRouteToSearchPin() {
    if (_searchPin == null) return;
    _routeToPin = true;
    _isRouteGuided = true;
    _refreshRoadRoute(force: true);
    notifyListeners();
  }

  void _closeSearchKeepingResult() {
    _searchTimer?.cancel();
    _searchRequest++;
    _searchQuery = '';
    _searchPanelOpen = false;
    _isSearching = false;
  }

  void _moveCamera(double? latitude, double? longitude) {
    if (latitude == null || longitude == null) return;
    _cameraTarget = GeoPoint(latitude: latitude, longitude: longitude);
    _cameraVersion++;
  }

  void selectCategory(String categoryKey) {
    _selectedCategoryKey = categoryKey;
    _ensureSelectedPlaceIsVisible();
    _refreshRoadRoute();
    notifyListeners();
  }

  void selectPlace(Place place) {
    _selectedPlace = place;
    if (_isRouteGuided && !_routeToPin) _refreshRoadRoute();
    notifyListeners();
  }

  /// Rute dari posisi pengguna ke [place] mengikuti jalan.
  void startGuidedRoute(Place place) {
    _selectedPlace = place;
    _isRouteGuided = true;
    _routeToPin = false;
    _refreshRoadRoute(force: true);
    notifyListeners();
  }

  /// Dipanggil dari halaman lain: pilih tempat & reset filter agar markernya
  /// terlihat. [withRoute] = "Petunjuk Arah" (rute jalan); false = "Tampilkan
  /// di Maps" (hanya menyorot lokasi tempat).
  void focusPlace(String placeId, {bool withRoute = true}) {
    if (!_loaded) {
      _pendingFocusPlaceId = placeId;
      _pendingFocusWithRoute = withRoute;
      return;
    }
    final place = _findPlace(placeId);
    if (place == null) return;
    _selectedCategoryKey = allCategoryKey;
    _searchQuery = '';
    if (withRoute) {
      startGuidedRoute(place);
    } else {
      if (_isRouteGuided) cancelRoute(); // tampilkan lokasi saja, tanpa rute lama
      selectSearchPlace(place);
    }
  }

  void updateUserPosition(GeoPoint position) {
    _userPosition = position;
    // Hitung ulang rute ke tempat hanya bila pengguna bergeser cukup jauh.
    final origin = _routingOrigin;
    if (_isRouteGuided &&
        (origin == null || _hitungJarak.execute(from: origin, to: position) > rerouteThresholdMeters)) {
      _refreshRoadRoute();
    }
    notifyListeners();
  }

  /// Ganti moda (jalan kaki / kendaraan) dan hitung ulang rute.
  void setTravelMode(ModeRute mode) {
    if (_travelMode == mode) return;
    _travelMode = mode;
    _refreshRoadRoute(force: true);
    notifyListeners();
  }

  Future<void> retryRoute() async => _refreshRoadRoute(force: true);

  // ---------------------------------------------------------------------------
  // Lokasi
  // ---------------------------------------------------------------------------

  /// Mulai melacak lokasi. Hanya dipanggil saat halaman peta terlihat dan
  /// dihentikan lewat [stopLocationTracking] agar tidak boros baterai.
  Future<void> startLocationTracking() async {
    if (_isTracking) return;
    _isTracking = true;
    _locationFailed = false;
    notifyListeners();

    try {
      final access = await _periksaAksesLokasi.execute();
      if (!_isTracking) return;
      _locationAccess = access;

      if (access != LocationAccess.granted) {
        _startWalkSimulation();
        notifyListeners();
        return;
      }

      _isSimulatedLocation = false;
      _stopSimulation();
      final current = await _pantauLokasiPengguna.posisiSaatIni();
      if (!_isTracking) return;
      updateUserPosition(current);

      await _positionSubscription?.cancel();
      _positionSubscription = _pantauLokasiPengguna.execute().listen(
        updateUserPosition,
        onError: (Object error) {
          AppLogger.error('Location stream error', error);
          _locationFailed = true;
          _startWalkSimulation();
          notifyListeners();
        },
      );
    } catch (error) {
      AppLogger.error('Failed to get location', error);
      _locationFailed = true;
      _startWalkSimulation();
      notifyListeners();
    }
  }

  void stopLocationTracking() {
    _isTracking = false;
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _stopSimulation();
  }

  Future<void> retryLocation() async {
    stopLocationTracking();
    await startLocationTracking();
  }

  Future<void> openAppSettings() => _bukaPengaturanLokasi.aplikasi();

  Future<void> openLocationSettings() => _bukaPengaturanLokasi.layananLokasi();

  void advanceSimulation() {
    final path = _route?.simulationPath ?? const <GeoPoint>[];
    if (path.isEmpty) return;
    _simulationStep = (_simulationStep + 1) % path.length;
    updateUserPosition(path[_simulationStep]);
  }

  int calculateDistance(Place place) {
    final position = _userPosition;
    final latitude = place.latitude;
    final longitude = place.longitude;
    if (position == null || latitude == null || longitude == null) return 0;

    return _hitungJarak.execute(
      from: position,
      to: GeoPoint(latitude: latitude, longitude: longitude),
    );
  }

  /// Jarak garis lurus (meter) dari posisi pengguna ke sebuah titik.
  int distanceTo(GeoPoint point) {
    final position = _userPosition;
    if (position == null) return 0;
    return _hitungJarak.execute(from: position, to: point);
  }

  /// Tombol Batal/Tutup rute: hentikan petunjuk arah, batalkan permintaan
  /// rute yang masih berjalan. Data tempat & pilihan tidak dihapus.
  void cancelRoute() {
    _isRouteGuided = false;
    _routeToPin = false;
    _refreshRoadRoute();
    notifyListeners();
  }

  void clearRouteGuide() => cancelRoute();

  // ---------------------------------------------------------------------------
  // Routing mengikuti jalan
  // ---------------------------------------------------------------------------

  /// Titik yang perlu dirutekan saat ini (kosong = tidak ada rute aktif).
  List<GeoPoint> _routingTargets() {
    final origin = _userPosition ?? _route?.initialUserPosition;
    if (!_isRouteGuided || origin == null) return const [];
    final pin = _searchPin;
    if (_routeToPin) return pin == null ? const [] : [origin, pin.point];
    final place = _selectedPlace;
    if (place == null) return const [];
    final latitude = place.latitude;
    final longitude = place.longitude;
    if (latitude == null || longitude == null) return const [];
    return [origin, GeoPoint(latitude: latitude, longitude: longitude)];
  }

  void _refreshRoadRoute({bool force = false}) {
    final targets = _routingTargets();
    if (targets.length < 2) {
      _routingRequest++; // abaikan respons yang masih berjalan
      _roadRoute = null;
      _routingError = null;
      _isRouting = false;
      _routingKey = null;
      _routingOrigin = null;
      return;
    }
    final key = '${_travelMode.name}|${targets.map((p) => '${p.latitude.toStringAsFixed(5)},${p.longitude.toStringAsFixed(5)}').join(';')}';
    if (!force && key == _routingKey) return;
    _routingKey = key;
    _routingOrigin = targets.first;
    unawaited(_requestRoute(targets, _travelMode));
  }

  Future<void> _requestRoute(List<GeoPoint> targets, ModeRute mode) async {
    final request = ++_routingRequest;
    _isRouting = true;
    _routingError = null;
    _roadRoute = null; // jangan tampilkan rute lama / garis lurus sementara
    notifyListeners();
    try {
      final result = await _cariRuteJalan.execute(titik: targets, mode: mode);
      if (request != _routingRequest) return;
      _roadRoute = result;
    } catch (error) {
      if (request != _routingRequest) return;
      _roadRoute = null;
      _routingError = ErrorMapper.toMessage(error);
      _routingKey = null; // izinkan coba lagi
    }
    _isRouting = false;
    notifyListeners();
  }

  Place? _findPlace(String? id) {
    if (id == null) return null;
    for (final place in _places) {
      if (place.id == id) return place;
    }
    return null;
  }

  void _ensureSelectedPlaceIsVisible() {
    final available = filteredPlaces;
    if (available.isEmpty) {
      _selectedPlace = null;
    } else if (_selectedPlace == null ||
        !available.any((place) => place.id == _selectedPlace!.id)) {
      _selectedPlace = available.first;
    }
  }

  void _startWalkSimulation() {
    _isSimulatedLocation = true;
    _userPosition ??= _route?.initialUserPosition;
    if (!_isTracking || (_simulationTimer?.isActive ?? false)) return;
    if (_route?.simulationPath.isEmpty ?? true) return;
    _simulationTimer = Timer.periodic(
      simulationInterval,
      (_) => advanceSimulation(),
    );
  }

  void _stopSimulation() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
  }

  @override
  void dispose() {
    _routingRequest++;
    _searchRequest++;
    _searchTimer?.cancel();
    stopLocationTracking();
    super.dispose();
  }
}
