import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../features/account/data/repositories/profile_repository_api.dart';
import '../../features/account/data/repositories/profile_repository_memory.dart';
import '../../features/account/domain/repositories/profile_repository.dart';
import '../../features/account/domain/usecases/ambil_profil.dart';
import '../../features/account/domain/usecases/ubah_profil.dart';
import '../../features/account/presentation/viewmodels/profile_view_model.dart';
import '../../features/admin/data/repositories/place_photo_repository_api.dart';
import '../../features/admin/data/repositories/place_photo_repository_mock.dart';
import '../../features/admin/domain/repositories/place_photo_repository.dart';
import '../../features/admin/domain/usecases/ambil_foto_tempat.dart';
import '../../features/admin/domain/usecases/ambil_lokasi_foto.dart';
import '../../features/admin/domain/usecases/ambil_riwayat_foto.dart';
import '../../features/admin/domain/usecases/kirim_foto_tempat.dart';
import '../../features/admin/presentation/viewmodels/place_photo_view_model.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/datasources/session_local_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_api.dart';
import '../../features/auth/data/repositories/auth_repository_mock.dart';
import '../../features/auth/data/repositories/device_repository_api.dart';
import '../../features/auth/data/session/session_store.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/repositories/device_repository.dart';
import '../../features/auth/domain/usecases/ambil_pengguna_aktif.dart';
import '../../features/auth/domain/usecases/cek_akses_admin.dart';
import '../../features/auth/domain/usecases/daftarkan_perangkat.dart';
import '../../features/auth/domain/usecases/login_user.dart';
import '../../features/auth/domain/usecases/logout_user.dart';
import '../../features/auth/domain/usecases/pulihkan_sesi.dart';
import '../../features/auth/domain/usecases/register_user.dart';
import '../../features/auth/domain/usecases/segarkan_pengguna_aktif.dart';
import '../../features/auth/presentation/viewmodels/auth_view_model.dart';
import '../../features/category/data/repositories/category_repository_api.dart';
import '../../features/category/data/repositories/category_repository_memory.dart';
import '../../features/category/domain/repositories/category_repository.dart';
import '../../features/category/domain/usecases/ambil_detail_place.dart';
import '../../features/category/domain/usecases/ambil_kategori.dart';
import '../../features/category/domain/usecases/ambil_place_by_kategori.dart';
import '../../features/category/domain/usecases/ambil_ulasan.dart';
import '../../features/category/domain/usecases/hapus_ulasan.dart';
import '../../features/category/domain/usecases/tambah_ulasan.dart';
import '../../features/category/presentation/viewmodels/category_view_model.dart';
import '../../features/category/presentation/viewmodels/place_detail_view_model.dart';
import '../../features/home/data/repositories/home_repository_memory.dart';
import '../../features/home/domain/usecases/ambil_kategori_beranda.dart';
import '../../features/home/presentation/viewmodels/home_view_model.dart';
import '../../features/map/data/repositories/pencarian_repository_api.dart';
import '../../features/map/data/repositories/pencarian_repository_memory.dart';
import '../../features/map/data/repositories/rekomendasi_repository_api.dart';
import '../../features/map/data/repositories/routing_repository_api.dart';
import '../../features/map/data/repositories/tour_repository_memory.dart';
import '../../features/map/data/repositories/user_location_repository_device.dart';
import '../../features/map/domain/repositories/pencarian_repository.dart';
import '../../features/map/domain/repositories/rekomendasi_repository.dart';
import '../../features/map/domain/repositories/routing_repository.dart';
import '../../features/map/domain/repositories/tour_repository.dart';
import '../../features/map/domain/usecases/ambil_rekomendasi_terdekat.dart';
import '../../features/map/domain/usecases/ambil_rute_tour.dart';
import '../../features/map/domain/usecases/ambil_titik_tour.dart';
import '../../features/map/domain/usecases/buka_pengaturan_lokasi.dart';
import '../../features/map/domain/usecases/cari_lokasi.dart';
import '../../features/map/domain/usecases/cari_rute_jalan.dart';
import '../../features/map/domain/usecases/hitung_jarak.dart';
import '../../features/map/domain/usecases/pantau_lokasi_pengguna.dart';
import '../../features/map/domain/usecases/periksa_akses_lokasi.dart';
import '../../features/map/presentation/viewmodels/map_access_view_model.dart';
import '../../features/map/presentation/viewmodels/map_view_model.dart';
import '../../features/map/presentation/viewmodels/nearby_recommendation_view_model.dart';
import '../../features/ticket/data/datasources/ticket_remote_datasource.dart';
import '../../features/ticket/data/repositories/ticket_repository_api.dart';
import '../../features/ticket/domain/repositories/ticket_repository.dart';
import '../../features/ticket/domain/usecases/ambil_tiket.dart';
import '../../features/ticket/domain/usecases/ambil_tiket_saya.dart';
import '../../features/ticket/domain/usecases/buat_pesanan.dart';
import '../../features/ticket/domain/usecases/hitung_total.dart';
import '../../features/ticket/domain/usecases/ambil_info_pembelian.dart';
import '../../features/ticket/domain/usecases/ambil_riwayat_transaksi.dart';
import '../../features/ticket/domain/usecases/batalkan_pesanan.dart';
import '../../features/ticket/domain/usecases/cek_akses_peta.dart';
import '../../features/ticket/domain/usecases/cek_status_pesanan.dart';
import '../../features/ticket/domain/usecases/mulai_pembayaran.dart';
import '../../features/ticket/presentation/viewmodels/ticket_view_model.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/interceptors/auth_interceptor.dart';
import '../network/interceptors/logging_interceptor.dart';
import '../routing/app_routes.dart';
import '../services/camera_service.dart';
import '../services/photo_picker_service.dart';
import '../services/location_service.dart';
import '../services/notification_payload.dart';
import '../services/notification_service.dart';
import '../services/external_link_service.dart';
import '../storage/preferences_storage.dart';
import '../storage/secure_storage.dart';
import '../storage/token_storage.dart';
import '../utils/app_logger.dart';

/// Index tab beranda.
class HomeTab {
  static const home = 0;
  static const ticket = 1;
  static const map = 2;
  static const account = 3;

  const HomeTab._();
}

/// Composition root: membuat & menyambungkan seluruh service, repository,
/// use case, dan ViewModel. Pilihan mock vs API ditentukan di sini saja,
/// sehingga mengganti sumber data tidak menyentuh View / ViewModel.
class AppDependencies {
  final AppConfig config;
  final SecureStorage secureStorage;
  final PreferencesStorage preferences;
  final TokenStorage tokenStorage;
  final SessionStore sessionStore;
  final LocationService locationService;
  final CameraService cameraService;
  final PhotoPickerService photoPickerService;
  final NotificationService notificationService;
  final ExternalLinkService externalLinkService;
  final ApiClient? apiClient;

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Tab aktif di HomePage, dapat diubah dari halaman mana pun.
  final ValueNotifier<int> homeTab = ValueNotifier<int>(HomeTab.home);

  NotificationPayload? _pendingNotification;
  bool _homeReady = false;
  StreamSubscription<String>? _deviceRegistrationSubscription;

  late final AuthRepository authRepository;
  late final DeviceRepository deviceRepository;
  late final CategoryRepository categoryRepository;
  late final ProfileRepository profileRepository;
  late final TicketRepository ticketRepository;
  late final TourRepository tourRepository;
  late final RoutingRepository routingRepository;
  late final PencarianRepository pencarianRepository;
  late final RekomendasiRepository rekomendasiRepository;
  late final UserLocationRepositoryDevice _locationRepository;
  late final PlacePhotoRepository placePhotoRepository;

  late final AmbilPenggunaAktif _ambilPenggunaAktif;
  late final CekAksesAdmin _cekAksesAdmin;
  late final DaftarkanPerangkat _daftarkanPerangkat;

  late final AuthViewModel authViewModel;
  late final HomeViewModel homeViewModel;
  late final ProfileViewModel profileViewModel;
  late final TicketViewModel ticketViewModel;
  late final MapViewModel mapViewModel;

  /// Hak akses Maps (tiket valid hari ini) dari backend.
  late final MapAccessViewModel mapAccessViewModel;

  AppDependencies._({
    required this.config,
    required this.secureStorage,
    required this.preferences,
    required this.tokenStorage,
    required this.sessionStore,
    required this.locationService,
    required this.cameraService,
    required this.photoPickerService,
    required this.notificationService,
    required this.externalLinkService,
    required this.apiClient,
  });

  factory AppDependencies.create({
    required AppConfig config,
    SecureStorage? secureStorage,
    PreferencesStorage? preferences,
    LocationService? locationService,
    CameraService? cameraService,
    PhotoPickerService? photoPickerService,
    NotificationService? notificationService,
    ExternalLinkService? externalLinkService,
    http.Client? httpClient,
  }) {
    final secure = secureStorage ?? FlutterSecureStorageAdapter();
    final tokenStorage = TokenStorage(secure);
    late final AppDependencies deps;

    final apiClient = config.hasApiBaseUrl
        ? ApiClient(
            baseUrl: config.apiBaseUrl,
            httpClient: httpClient,
            timeout: config.requestTimeout,
            interceptors: [
              AuthInterceptor(
                tokenStorage: tokenStorage,
                onUnauthorized: () => deps.handleSessionExpired(),
              ),
              const LoggingInterceptor(),
            ],
          )
        : null;

    deps = AppDependencies._(
      config: config,
      secureStorage: secure,
      preferences: preferences ?? SharedPreferencesStorage(),
      tokenStorage: tokenStorage,
      sessionStore: SessionStore(),
      locationService: locationService ?? const GeolocatorLocationService(),
      cameraService: cameraService ?? DeviceCameraService(),
      photoPickerService: photoPickerService ?? DevicePhotoPickerService(),
      notificationService:
          notificationService ??
          FirebaseNotificationService(enabled: config.enablePushNotification),
      externalLinkService: externalLinkService ?? const UrlLauncherLinkService(),
      apiClient: apiClient,
    );
    deps._wire();
    AppLogger.info(
      'Data source: ${config.dataSource.name}, map: OpenStreetMap',
    );
    return deps;
  }

  bool get _useApi => config.isApiMode && apiClient != null;

  void _wire() {
    // Repositories (Data layer) -----------------------------------------
    final sessionLocal = SessionLocalDataSource(
      storage: secureStorage,
      tokenStorage: tokenStorage,
    );
    if (_useApi) {
      final api = apiClient!;
      authRepository = AuthRepositoryApi(
        remote: AuthRemoteDataSource(api),
        local: sessionLocal,
        sessionStore: sessionStore,
      );
      deviceRepository = DeviceRepositoryApi(api);
      categoryRepository = CategoryRepositoryApi(api, config.resolveMediaUrl);
      profileRepository = ProfileRepositoryApi(api);
      ticketRepository = TicketRepositoryApi(
        remote: TicketRemoteDataSource(api),
      );
      placePhotoRepository = PlacePhotoRepositoryApi(api);
    } else {
      authRepository = AuthRepositoryMock(
        local: sessionLocal,
        sessionStore: sessionStore,
        adminEmail: config.mockAdminEmail,
      );
      deviceRepository = const DeviceRepositoryNoop();
      categoryRepository = CategoryRepositoryMemory();
      profileRepository = ProfileRepositoryMemory(sessionStore: sessionStore);
      // Tanpa backend tidak ada pembelian/pembayaran (tidak ada simulasi).
      ticketRepository = const TicketRepositoryUnavailable();
      placePhotoRepository = PlacePhotoRepositoryMock();
    }
    // Titik wisata memakai katalog (mock / API); rute simulasi tetap lokal.
    tourRepository = TourRepositoryMemory(
      categoryRepository: categoryRepository,
    );
    // Pencarian peta & rekomendasi AI terdekat (mode API lewat backend).
    pencarianRepository = _useApi
        ? PencarianRepositoryApi(apiClient!, config.resolveMediaUrl)
        : PencarianRepositoryMemory(categoryRepository);
    rekomendasiRepository = _useApi
        ? RekomendasiRepositoryApi(apiClient!, config.resolveMediaUrl)
        : const RekomendasiRepositoryUnavailable();
    // Routing mengikuti jalan hanya lewat backend (API key di server).
    routingRepository = _useApi
        ? RoutingRepositoryApi(apiClient!)
        : const RoutingRepositoryUnavailable();
    final locationRepository = _locationRepository = UserLocationRepositoryDevice(
      locationService: locationService,
    );

    // Use case lintas fitur (Domain layer) ------------------------------
    _ambilPenggunaAktif = AmbilPenggunaAktif(repository: sessionStore);
    _cekAksesAdmin = CekAksesAdmin(repository: sessionStore);
    _daftarkanPerangkat = DaftarkanPerangkat(
      repository: deviceRepository,
      sessionRepository: sessionStore,
    );

    // Global ViewModels (Presentation layer) ----------------------------
    final loginUser = LoginUser(repository: authRepository);
    authViewModel = AuthViewModel(
      loginUser: loginUser,
      registerUser: RegisterUser(repository: authRepository),
      pulihkanSesi: PulihkanSesi(repository: authRepository),
      logoutUser: LogoutUser(
        repository: authRepository,
        deviceRepository: deviceRepository,
      ),
    );
    homeViewModel = HomeViewModel(
      ambilKategoriBeranda: AmbilKategoriBeranda(
        repository: HomeRepositoryMemory(
          categoryRepository: categoryRepository,
        ),
      ),
      ambilSemuaKategori: AmbilKategori(repository: categoryRepository),
    );
    profileViewModel = ProfileViewModel(
      ambilProfil: AmbilProfil(repository: profileRepository),
      ubahProfil: UbahProfil(repository: profileRepository),
    );
    final hitungTotal = HitungTotal(repository: ticketRepository);
    ticketViewModel = TicketViewModel(
      ambilTiket: AmbilTiket(repository: ticketRepository),
      ambilTiketSaya: AmbilTiketSaya(repository: ticketRepository),
      ambilRiwayatTransaksi: AmbilRiwayatTransaksi(repository: ticketRepository),
      ambilInfoPembelian: AmbilInfoPembelian(repository: ticketRepository),
      buatPesanan: BuatPesanan(repository: ticketRepository),
      hitungTotal: hitungTotal,
      mulaiPembayaran: MulaiPembayaran(repository: ticketRepository),
      cekStatusPesanan: CekStatusPesanan(repository: ticketRepository),
      batalkanPesanan: BatalkanPesanan(repository: ticketRepository),
      ambilPenggunaAktif: _ambilPenggunaAktif,
      segarkanPengguna: SegarkanPenggunaAktif(repository: authRepository),
    );
    mapAccessViewModel = MapAccessViewModel(cekAksesPeta: CekAksesPeta(repository: ticketRepository));
    mapViewModel = MapViewModel(
      ambilTitikTour: AmbilTitikTour(repository: tourRepository),
      ambilRuteTour: AmbilRuteTour(repository: tourRepository),
      ambilKategori: AmbilKategori(repository: categoryRepository),
      cariRuteJalan: CariRuteJalan(repository: routingRepository),
      cariLokasi: CariLokasi(repository: pencarianRepository),
      hitungJarak: const HitungJarak(),
      periksaAksesLokasi: PeriksaAksesLokasi(repository: locationRepository),
      pantauLokasiPengguna: PantauLokasiPengguna(
        repository: locationRepository,
      ),
      bukaPengaturanLokasi: BukaPengaturanLokasi(
        repository: locationRepository,
      ),
    );

    // ID FCM baru / diperbarui -> daftarkan ke backend bila sudah login.
    _deviceRegistrationSubscription = notificationService.onDeviceRegistered
        .listen(_registerDevice);
  }

  // Factory ViewModel per halaman ------------------------------------------

  CategoryViewModel createCategoryViewModel() => CategoryViewModel(
    ambilPlaceByKategori: AmbilPlaceByKategori(repository: categoryRepository),
  );

  PlaceDetailViewModel createPlaceDetailViewModel() => PlaceDetailViewModel(
    ambilDetailPlace: AmbilDetailPlace(repository: categoryRepository),
    ambilUlasan: AmbilUlasan(repository: categoryRepository),
    tambahUlasan: TambahUlasan(repository: categoryRepository),
    hapusUlasan: HapusUlasan(repository: categoryRepository),
  );

  NearbyRecommendationViewModel createNearbyRecommendationViewModel() => NearbyRecommendationViewModel(
    periksaAksesLokasi: PeriksaAksesLokasi(repository: _locationRepository),
    pantauLokasiPengguna: PantauLokasiPengguna(repository: _locationRepository),
    bukaPengaturanLokasi: BukaPengaturanLokasi(repository: _locationRepository),
    ambilRekomendasi: AmbilRekomendasiTerdekat(repository: rekomendasiRepository),
  );

  PlacePhotoViewModel createPlacePhotoViewModel() => PlacePhotoViewModel(
    ambilTempat: AmbilTitikTour(repository: tourRepository),
    ambilFotoTempat: AmbilFotoTempat(cameraService: cameraService),
    ambilLokasiFoto: AmbilLokasiFoto(locationService: locationService),
    kirimFotoTempat: KirimFotoTempat(repository: placePhotoRepository),
    ambilRiwayatFoto: AmbilRiwayatFoto(repository: placePhotoRepository),
    cekAksesAdmin: _cekAksesAdmin,
  );

  // Aksi lintas fitur --------------------------------------------------------

  /// Membuka tab peta dan memfokuskan tempat tertentu ([withRoute] = petunjuk arah).
  void openMapForPlace(String placeId, {bool withRoute = true}) {
    mapViewModel.focusPlace(placeId, withRoute: withRoute);
    homeTab.value = HomeTab.map;
    navigatorKey.currentState?.popUntil(
      (route) => route.settings.name == AppRoutes.home || route.isFirst,
    );
  }

  /// Navigasi dari notifikasi yang ditekan. Bila pengguna belum login atau
  /// beranda belum tampil (misal aplikasi dibuka dari kondisi terminated),
  /// notifikasi disimpan dan diproses setelah [markHomeReady].
  void openNotification(NotificationPayload payload) {
    if (!sessionStore.isLoggedIn || !_homeReady) {
      _pendingNotification = payload;
      return;
    }
    _navigateToNotificationTarget(payload);
  }

  /// Dipanggil HomePage setelah frame pertama.
  void markHomeReady() {
    _homeReady = true;
    // Perangkat yang sudah punya ID FCM didaftarkan ke akun yang login.
    _registerDevice(notificationService.deviceRegistrationId);
    final pending = _pendingNotification;
    _pendingNotification = null;
    if (pending != null && sessionStore.isLoggedIn) {
      _navigateToNotificationTarget(pending);
    }
  }

  void _registerDevice(String? deviceToken) {
    unawaited(
      _daftarkanPerangkat
          .execute(deviceToken: deviceToken)
          .catchError((Object error) {
            AppLogger.warning('Pendaftaran perangkat FCM gagal: ${error.runtimeType}');
            return false;
          }),
    );
  }

  void _navigateToNotificationTarget(NotificationPayload payload) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    final targetId = payload.targetId;
    switch (payload.type) {
      case NotificationType.ticket:
      case NotificationType.payment:
        if (targetId != null) {
          navigator.pushNamed(AppRoutes.ticketDetail, arguments: targetId);
        } else {
          navigator.pushNamed(AppRoutes.myTickets);
        }
      case NotificationType.place:
        if (targetId != null) {
          navigator.pushNamed(
            AppRoutes.placeDetail,
            arguments: PlaceDetailArgs(placeId: targetId),
          );
        }
      case NotificationType.general:
        break;
    }
  }

  /// Logout: lepas perangkat dari notifikasi, hapus sesi aman, lalu
  /// bersihkan state pengguna sebelumnya.
  Future<void> logout() => _logout(releaseDevice: true);

  bool _loggingOut = false;

  Future<void> _logout({required bool releaseDevice}) async {
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      await authViewModel.logout(
        deviceToken: releaseDevice
            ? notificationService.deviceRegistrationId
            : null,
      );
      await _clearUserState();
    } finally {
      _loggingOut = false;
    }
  }

  /// Dipanggil interceptor saat server membalas 401. Token sudah tidak
  /// berlaku, jadi perangkat tidak dilepas lewat API (akan menghasilkan 401
  /// berulang); server membersihkan token FCM yang tidak valid sendiri.
  Future<void> handleSessionExpired() async {
    if (!sessionStore.isLoggedIn || _loggingOut) return;
    await _logout(releaseDevice: false);
    navigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.login,
      (_) => false,
    );
  }

  Future<void> _clearUserState() async {
    _homeReady = false;
    _pendingNotification = null;
    await profileRepository.clear();
    await ticketRepository.clear();
    profileViewModel.reset();
    ticketViewModel.reset();
    mapViewModel.stopLocationTracking();
    mapAccessViewModel.reset();
    homeTab.value = HomeTab.home;
  }

  void dispose() {
    _deviceRegistrationSubscription?.cancel();
    authViewModel.dispose();
    homeViewModel.dispose();
    profileViewModel.dispose();
    ticketViewModel.dispose();
    mapViewModel.dispose();
    mapAccessViewModel.dispose();
    homeTab.dispose();
    sessionStore.dispose();
    notificationService.dispose();
    apiClient?.close();
  }
}
