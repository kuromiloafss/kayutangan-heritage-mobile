import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/services/location_service.dart';
import 'package:kayutangan_heritage/features/category/data/repositories/category_repository_memory.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/tour_repository_memory.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/user_location_repository_device.dart';
import 'package:kayutangan_heritage/features/map/domain/entities/geo_point.dart';
import 'package:kayutangan_heritage/core/error/app_exception.dart';
import 'package:kayutangan_heritage/features/category/domain/usecases/ambil_kategori.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/routing_repository_api.dart';
import 'package:kayutangan_heritage/features/map/domain/entities/rute_jalan.dart';
import 'package:kayutangan_heritage/features/map/domain/repositories/routing_repository.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/cari_rute_jalan.dart';
import 'package:kayutangan_heritage/features/map/domain/entities/pencarian.dart';
import 'package:kayutangan_heritage/features/map/domain/repositories/pencarian_repository.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/cari_lokasi.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/pencarian_repository_memory.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/ambil_rute_tour.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/ambil_titik_tour.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/hitung_jarak.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/buka_pengaturan_lokasi.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/cari_tempat.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/pantau_lokasi_pengguna.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/periksa_akses_lokasi.dart';
import 'package:kayutangan_heritage/features/map/presentation/viewmodels/map_view_model.dart';

import 'helpers/fakes.dart';

MapViewModel _createViewModel(
  FakeLocationService locationService, {
  RoutingRepository routing = const RoutingRepositoryUnavailable(),
  CategoryRepositoryMemory? categories,
  PencarianRepository? pencarian,
}) {
  final categoryRepository = categories ?? CategoryRepositoryMemory();
  final tourRepository = TourRepositoryMemory(
    categoryRepository: categoryRepository,
  );
  final locationRepository = UserLocationRepositoryDevice(
    locationService: locationService,
  );
  return MapViewModel(
    ambilTitikTour: AmbilTitikTour(repository: tourRepository),
    ambilRuteTour: AmbilRuteTour(repository: tourRepository),
    ambilKategori: AmbilKategori(repository: categoryRepository),
    cariRuteJalan: CariRuteJalan(repository: routing),
    hitungJarak: const HitungJarak(),
    periksaAksesLokasi: PeriksaAksesLokasi(repository: locationRepository),
    pantauLokasiPengguna: PantauLokasiPengguna(repository: locationRepository),
    bukaPengaturanLokasi: BukaPengaturanLokasi(repository: locationRepository),
    cariLokasi: CariLokasi(repository: pencarian ?? PencarianRepositoryMemory(categoryRepository)),
    simulationInterval: const Duration(hours: 1),
    searchDebounce: const Duration(milliseconds: 30),
  );
}

void main() {
  routingTests();
  searchAndCancelTests();
  test(
    'tour points reuse category places and provide a simulation route',
    () async {
      final repository = TourRepositoryMemory(
        categoryRepository: CategoryRepositoryMemory(),
      );

      final places = await AmbilTitikTour(repository: repository).execute();
      final route = await AmbilRuteTour(repository: repository).execute();

      expect(places, hasLength(11));
      expect(places.first.id, '1');
      expect(route.simulationPath, hasLength(6));
      expect(route.initialUserPosition.latitude, -7.9788);
      expect(route.mapCenter.longitude, 112.6305);
    },
  );

  test('distance calculation returns rounded meters', () {
    const calculateDistance = HitungJarak();

    expect(
      calculateDistance.execute(
        from: const GeoPoint(latitude: -7.9788, longitude: 112.6310),
        to: const GeoPoint(latitude: -7.9792, longitude: 112.6312),
      ),
      inInclusiveRange(49, 51),
    );
  });

  test(
    'map view model filters places and advances the simulated route',
    () async {
      final viewModel = _createViewModel(FakeLocationService());
      addTearDown(viewModel.dispose);
      await viewModel.ambilDataPeta();

      viewModel.selectCategory('cafe');
      viewModel.setSearchQuery('Kopi');
      expect(viewModel.filteredPlaces.map((place) => place.id), ['5']);
      expect(viewModel.selectedPlace?.id, '5');

      viewModel.advanceSimulation();
      expect(viewModel.userPosition?.latitude, -7.9790);
      expect(viewModel.userPosition?.longitude, 112.6312);
    },
  );

  test(
    'granted location reads the device position once and then streams',
    () async {
      final location = FakeLocationService();
      final viewModel = _createViewModel(location);
      addTearDown(viewModel.dispose);
      await viewModel.ambilDataPeta();

      await viewModel.startLocationTracking();
      expect(location.currentPositionCalls, 1);
      expect(viewModel.isSimulatedLocation, isFalse);
      expect(viewModel.userPosition?.latitude, -7.9780);

      location.controller.add((latitude: -7.9770, longitude: 112.6290));
      await Future<void>.delayed(Duration.zero);
      expect(viewModel.userPosition?.latitude, -7.9770);

      viewModel.stopLocationTracking();
      expect(viewModel.isTracking, isFalse);
    },
  );

  test('disabled GPS falls back to a flagged simulated position', () async {
    final viewModel = _createViewModel(
      FakeLocationService(access: LocationAccess.serviceDisabled),
    );
    addTearDown(viewModel.dispose);
    await viewModel.ambilDataPeta();

    await viewModel.startLocationTracking();
    expect(viewModel.locationAccess, LocationAccess.serviceDisabled);
    expect(viewModel.isSimulatedLocation, isTrue);
    expect(viewModel.userPosition, isNotNull);
  });

  test('focusing a place before data loads is applied after loading', () async {
    final viewModel = _createViewModel(FakeLocationService());
    addTearDown(viewModel.dispose);

    viewModel.focusPlace('7');
    await viewModel.ambilDataPeta();

    expect(viewModel.selectedPlace?.id, '7');
    expect(viewModel.isRouteGuided, isTrue);
    await pumpEventQueue();
    // Mode mock: routing jalan tidak tersedia → pesan error, BUKAN garis lurus.
    expect(viewModel.roadRoutePoints, isEmpty);
    expect(viewModel.routingError, contains('server'));
  });

  test('CariTempat filters by category key and case-insensitive name', () async {
    final places = await CategoryRepositoryMemory().getTourPlaces();
    const cari = CariTempat();
    expect(cari.execute(places: places), hasLength(places.length));
    final first = places.first;
    final byCategory = cari.execute(places: places, categoryKey: first.categoryKey);
    expect(byCategory.every((p) => p.categoryKey == first.categoryKey), isTrue);
    final byName = cari.execute(
      places: places,
      query: '  ${first.title.toUpperCase()} ',
    );
    expect(byName.map((p) => p.id), contains(first.id));
    expect(cari.execute(places: places, query: 'tidak-ada-tempat-ini'), isEmpty);
  });

}

class _FakeRoutingRepository implements RoutingRepository {
  final List<({List<GeoPoint> titik, ModeRute mode})> calls = [];
  AppException? failWith;

  @override
  Future<RuteJalan> cariRute({required List<GeoPoint> titik, required ModeRute mode}) async {
    calls.add((titik: titik, mode: mode));
    final error = failWith;
    if (error != null) throw error;
    final from = titik.first;
    final to = titik.last;
    // Geometri berbentuk "L" (mengikuti jalan), bukan garis lurus 2 titik.
    return RuteJalan(
      mode: mode,
      geometry: [
        from,
        GeoPoint(latitude: from.latitude, longitude: (from.longitude + to.longitude) / 2),
        GeoPoint(latitude: to.latitude, longitude: (from.longitude + to.longitude) / 2),
        to,
      ],
      distanceMeters: mode == ModeRute.jalan ? 420 : 980,
      durationSeconds: mode == ModeRute.jalan ? 300 : 70,
    );
  }
}

void routingTests() {
  group('routing mengikuti jalan', () {
    test('rute ke tempat memakai geometri Routing API, jarak & waktu dari response', () async {
      final routing = _FakeRoutingRepository();
      final vm = _createViewModel(FakeLocationService(), routing: routing);
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      final place = vm.places.firstWhere((p) => p.latitude != null);

      vm.startGuidedRoute(place);
      expect(vm.isRouting, isTrue);
      await pumpEventQueue();

      expect(routing.calls.single.mode, ModeRute.jalan);
      expect(routing.calls.single.titik.last.latitude, place.latitude);
      expect(vm.roadRoutePoints, hasLength(4)); // seluruh geometri, bukan 2 titik
      expect(vm.roadRoute?.distanceMeters, 420);
      expect(vm.roadRoute?.durationSeconds, 300);
    });

    test('ganti moda kendaraan → minta ulang dengan mode kendaraan', () async {
      final routing = _FakeRoutingRepository();
      final vm = _createViewModel(FakeLocationService(), routing: routing);
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      vm.startGuidedRoute(vm.places.firstWhere((p) => p.latitude != null));
      await pumpEventQueue();
      vm.setTravelMode(ModeRute.kendaraan);
      await pumpEventQueue();
      expect(routing.calls.last.mode, ModeRute.kendaraan);
      expect(vm.roadRoute?.distanceMeters, 980);
    });

    test('rute tidak ditemukan / error → pesan jelas, tidak ada garis lurus', () async {
      final routing = _FakeRoutingRepository()
        ..failWith = const NotFoundException(userMessage: 'Rute melalui jalan tidak ditemukan untuk titik tersebut.');
      final vm = _createViewModel(FakeLocationService(), routing: routing);
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      vm.startGuidedRoute(vm.places.firstWhere((p) => p.latitude != null));
      await pumpEventQueue();
      expect(vm.roadRoutePoints, isEmpty);
      expect(vm.routingError, contains('tidak ditemukan'));

      routing.failWith = null; // layanan pulih → coba lagi berhasil
      await vm.retryRoute();
      await pumpEventQueue();
      expect(vm.routingError, isNull);
      expect(vm.roadRoutePoints, isNotEmpty);
    });

    test('pergeseran GPS kecil tidak memicu routing ulang; pergeseran jauh memicu', () async {
      final routing = _FakeRoutingRepository();
      final vm = _createViewModel(FakeLocationService(), routing: routing);
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      vm.startGuidedRoute(vm.places.firstWhere((p) => p.latitude != null));
      await pumpEventQueue();
      final origin = vm.userPosition!;
      vm.updateUserPosition(GeoPoint(latitude: origin.latitude + 0.00005, longitude: origin.longitude)); // ~5 m
      await pumpEventQueue();
      expect(routing.calls, hasLength(1));
      vm.updateUserPosition(GeoPoint(latitude: origin.latitude + 0.001, longitude: origin.longitude)); // ~110 m
      await pumpEventQueue();
      expect(routing.calls, hasLength(2));
    });

    test('filter peta memuat SEMUA kategori dari sumber data (termasuk tanpa tempat)', () async {
      final vm = _createViewModel(FakeLocationService());
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      final categories = await CategoryRepositoryMemory().getCategories(homeOnly: true);
      expect(vm.categoryKeys, containsAll(categories.map((c) => c.id)));
      final first = categories.first;
      expect(vm.categoryLabel(first.id), first.title);
      expect(vm.categoryEmoji(first.id), first.emoji);
      vm.selectCategory(first.id);
      expect(vm.filteredPlaces.every((p) => p.categoryKey == first.id), isTrue);
    });
  });
}


class _FakePencarianRepository implements PencarianRepository {
  final List<String> queries = [];
  HasilPencarian? result;
  Object? error;

  @override
  Future<HasilPencarian> cari(String query) async {
    queries.add(query);
    if (error != null) throw error!;
    return result ?? HasilPencarian(query: query);
  }
}

void searchAndCancelTests() {
  group('pencarian peta & tombol Batal', () {
    test('debounce: mengetik cepat hanya mengirim satu permintaan (kata kunci terakhir)', () async {
      final pencarian = _FakePencarianRepository();
      final vm = _createViewModel(FakeLocationService(), pencarian: pencarian);
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      vm.setSearchQuery('k');
      vm.setSearchQuery('ka');
      vm.setSearchQuery('kay');
      vm.setSearchQuery('kayu');
      expect(vm.isSearching, isTrue);
      expect(pencarian.queries, isEmpty, reason: 'belum lewat jeda debounce');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(pencarian.queries, ['kayu']);
      expect(vm.isSearching, isFalse);
      expect(vm.isSearchPanelOpen, isTrue);
    });

    test('hasil tempat resmi dari repository; nama & kategori dicari (mode mock)', () async {
      final vm = _createViewModel(FakeLocationService());
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      final target = vm.places.first;
      vm.setSearchQuery(target.categoryName.substring(0, 4));
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(vm.searchResult!.tempat, isNotEmpty);
      expect(vm.searchResult!.tempat.every((p) => p.categoryName == target.categoryName || p.title.toLowerCase().contains(target.categoryName.substring(0, 4).toLowerCase())), isTrue);
      expect(vm.searchResult!.lokasiLain, isEmpty);
    });

    test('memilih hasil → kamera pindah ke koordinat, tempat terpilih, panel tertutup', () async {
      final vm = _createViewModel(FakeLocationService());
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      final target = vm.places.last;
      vm.setSearchQuery(target.title);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final versi = vm.cameraVersion;
      vm.selectSearchPlace(vm.searchResult!.tempat.firstWhere((p) => p.id == target.id));
      expect(vm.selectedPlace!.id, target.id);
      expect(vm.cameraVersion, versi + 1);
      expect(vm.cameraTarget!.latitude, target.latitude);
      expect(vm.isSearchPanelOpen, isFalse);
      expect(vm.searchQuery, isEmpty, reason: 'semua marker kembali tampil');
      expect(vm.filteredPlaces.any((p) => p.id == target.id), isTrue);
    });

    test('state kosong & error pencarian', () async {
      final pencarian = _FakePencarianRepository();
      final vm = _createViewModel(FakeLocationService(), pencarian: pencarian);
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      vm.setSearchQuery('zzzz');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(vm.searchResult!.kosong, isTrue);
      pencarian.error = const NetworkException();
      vm.setSearchQuery('zzzzz');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(vm.searchError, isNotNull);
      expect(vm.searchResult, isNull);
    });

    test('Batal pencarian: hasil & kata kunci dibuang, permintaan yang tertunda diabaikan', () async {
      final pencarian = _FakePencarianRepository();
      final vm = _createViewModel(FakeLocationService(), pencarian: pencarian);
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      vm.setSearchQuery('kopi');
      vm.cancelSearch();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(pencarian.queries, isEmpty);
      expect(vm.searchQuery, isEmpty);
      expect(vm.isSearchPanelOpen, isFalse);
      expect(vm.filteredPlaces, hasLength(vm.places.length));
    });

    test('lokasi umum: marker sementara, rute ke lokasi itu, lalu Batal menghapus pin & rute', () async {
      final routing = _FakeRoutingRepository();
      final vm = _createViewModel(FakeLocationService(), routing: routing);
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      const lokasi = LokasiEksternal(nama: 'Alun-Alun Malang', point: GeoPoint(latitude: -7.9826, longitude: 112.6308));
      vm.selectExternalLocation(lokasi);
      expect(vm.searchPin, same(lokasi));
      expect(vm.cameraTarget!.latitude, -7.9826);
      vm.startRouteToSearchPin();
      await pumpEventQueue();
      expect(vm.isRoutingToPin, isTrue);
      expect(routing.calls.last.titik.last.latitude, -7.9826);
      expect(vm.roadRoutePoints, isNotEmpty);
      vm.clearSearchPin();
      expect(vm.searchPin, isNull);
      expect(vm.hasActiveRoute, isFalse);
      expect(vm.roadRoutePoints, isEmpty);
      expect(vm.places, isNotEmpty, reason: 'data tempat tersimpan tidak terhapus');
    });

    test('Batal rute saat masih menghitung: respons yang datang kemudian diabaikan', () async {
      final routing = _FakeRoutingRepository();
      final vm = _createViewModel(FakeLocationService(), routing: routing);
      addTearDown(vm.dispose);
      await vm.ambilDataPeta();
      vm.startGuidedRoute(vm.places.first);
      expect(vm.isRouting, isTrue);
      vm.cancelRoute();
      await pumpEventQueue();
      expect(vm.isRouting, isFalse);
      expect(vm.roadRoute, isNull, reason: 'hasil routing yang terlambat tidak ditampilkan');
      expect(vm.hasActiveRoute, isFalse);
      expect(vm.selectedPlace, isNotNull, reason: 'pilihan tempat tidak dihapus');
    });
  });
}
