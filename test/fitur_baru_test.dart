// Fitur: foto ulasan, hapus ulasan milik sendiri, rekomendasi AI terdekat
// (izin GPS / lokasi manual), serta interaksi peta (pinch zoom, tombol zoom,
// hasil pencarian, tombol Batal).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/di/app_scope.dart';
import 'package:kayutangan_heritage/core/services/location_service.dart';
import 'package:kayutangan_heritage/features/category/data/repositories/category_repository_memory.dart';
import 'package:kayutangan_heritage/features/category/domain/entities/foto_lampiran.dart';
import 'package:kayutangan_heritage/features/category/domain/entities/review.dart';
import 'package:kayutangan_heritage/features/category/domain/usecases/hapus_ulasan.dart';
import 'package:kayutangan_heritage/features/category/domain/usecases/tambah_ulasan.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/user_location_repository_device.dart';
import 'package:kayutangan_heritage/features/map/domain/entities/geo_point.dart';
import 'package:kayutangan_heritage/features/map/domain/entities/rekomendasi_terdekat.dart';
import 'package:kayutangan_heritage/features/map/domain/repositories/rekomendasi_repository.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/ambil_rekomendasi_terdekat.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/buka_pengaturan_lokasi.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/pantau_lokasi_pengguna.dart';
import 'package:kayutangan_heritage/features/map/domain/usecases/periksa_akses_lokasi.dart';
import 'package:kayutangan_heritage/features/map/presentation/viewmodels/nearby_recommendation_view_model.dart';
import 'package:kayutangan_heritage/features/map/presentation/views/tour_map_page.dart';
import 'package:kayutangan_heritage/features/map/presentation/views/nearby_recommendation_page.dart';
import 'package:kayutangan_heritage/core/components/app_network_image.dart';

import 'helpers/fakes.dart';

final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');

class _FakeRekomendasi implements RekomendasiRepository {
  final List<({GeoPoint lokasi, int? radius, String? preferensi})> calls = [];

  @override
  Future<RekomendasiTerdekat> terdekat({required GeoPoint lokasi, int? radiusMeter, String? preferensi}) async {
    calls.add((lokasi: lokasi, radius: radiusMeter, preferensi: preferensi));
    return RekomendasiTerdekat(sumber: 'ai', pesan: 'OK', radiusMeter: radiusMeter ?? 0, items: const []);
  }
}

NearbyRecommendationViewModel _nearbyVm(FakeLocationService location, _FakeRekomendasi rekomendasi) {
  final repo = UserLocationRepositoryDevice(locationService: location);
  return NearbyRecommendationViewModel(
    periksaAksesLokasi: PeriksaAksesLokasi(repository: repo),
    pantauLokasiPengguna: PantauLokasiPengguna(repository: repo),
    bukaPengaturanLokasi: BukaPengaturanLokasi(repository: repo),
    ambilRekomendasi: AmbilRekomendasiTerdekat(repository: rekomendasi),
  );
}

void main() {
  testWidgets('regresi: gambar selebar layar (width: infinity) tidak crash di kartu tempat', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(children: [AppNetworkImage(source: 'http://127.0.0.1:1/x.png', width: double.infinity, height: 160)]),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.byType(AppNetworkImage), findsOneWidget);
  });

  group('ulasan dengan foto', () {
    test('validasi foto: jumlah, ukuran, dan format dari isi file', () async {
      final repository = CategoryRepositoryMemory();
      final useCase = TambahUlasan(repository: repository);
      final ok = FotoLampiran(name: 'a.png', bytes: _png);
      final palsu = FotoLampiran(name: 'virus.jpg', bytes: Uint8List.fromList(utf8.encode('<?php echo 1; ?> bukan gambar')));
      final besar = FotoLampiran(name: 'besar.jpg', bytes: Uint8List(TambahUlasan.maxPhotoBytes + 1)..setAll(0, [0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0, 0, 0, 0, 0]));

      expect(TambahUlasan.validatePhoto(ok), isNull);
      expect(TambahUlasan.validatePhoto(palsu), contains('format'));
      expect(TambahUlasan.validatePhoto(besar), contains('5 MB'));
      await expectLater(
        useCase.execute(placeId: '1', userName: 'Ani', rating: 5, comment: 'Bagus sekali', photos: List.filled(6, ok)),
        throwsA(isA<ArgumentError>().having((e) => e.message, 'message', contains('Maksimal 5 foto'))),
      );
      await expectLater(
        useCase.execute(placeId: '1', userName: 'Ani', rating: 5, comment: 'Bagus sekali', photos: [ok, palsu]),
        throwsArgumentError,
      );
      final review = await useCase.execute(placeId: '1', userName: 'Ani', rating: 5, comment: 'Bagus sekali', photos: [ok, ok]);
      expect(review.comment, 'Bagus sekali');
    });

    test('hapus ulasan hanya untuk milik sendiri', () async {
      final repository = CategoryRepositoryMemory();
      final hapus = HapusUlasan(repository: repository);
      final milikAni = Review(id: '9', userId: '4', userName: 'Ani', rating: 4, createdAt: DateTime(2026), comment: 'Ok');
      expect(HapusUlasan.bolehHapus(milikAni, '4'), isTrue);
      expect(HapusUlasan.bolehHapus(milikAni, '5'), isFalse);
      expect(HapusUlasan.bolehHapus(milikAni, null), isFalse);
      await expectLater(hapus.execute(review: milikAni, currentUserId: '5'), throwsStateError);
      await hapus.execute(review: milikAni, currentUserId: '4');
    });
  });

  group('rekomendasi AI terdekat: lokasi', () {
    test('izin GPS diberikan → koordinat GPS dikirim ke backend', () async {
      final location = FakeLocationService(position: (latitude: -7.9831, longitude: 112.6316));
      final rekomendasi = _FakeRekomendasi();
      final vm = _nearbyVm(location, rekomendasi);
      addTearDown(vm.dispose);
      await vm.gunakanGps();
      expect(vm.sumber, SumberLokasi.gps);
      expect(rekomendasi.calls.single.lokasi.latitude, -7.9831);
      expect(rekomendasi.calls.single.radius, 1500);
      expect(vm.hasil, isNotNull);
    });

    test('izin ditolak → TIDAK ada koordinat dikirim; opsi lokasi manual muncul', () async {
      final location = FakeLocationService(access: LocationAccess.denied);
      final rekomendasi = _FakeRekomendasi();
      final vm = _nearbyVm(location, rekomendasi);
      addTearDown(vm.dispose);
      await vm.gunakanGps();
      expect(location.currentPositionCalls, 0, reason: 'posisi tidak dibaca tanpa izin');
      expect(rekomendasi.calls, isEmpty);
      expect(vm.perluLokasiManual, isTrue);
    });

    test('GPS mati / gagal → lokasi manual; Batal tidak mengubah lokasi; konfirmasi mengirim titik manual', () async {
      final location = FakeLocationService(access: LocationAccess.serviceDisabled);
      final rekomendasi = _FakeRekomendasi();
      final vm = _nearbyVm(location, rekomendasi);
      addTearDown(vm.dispose);
      await vm.gunakanGps();
      expect(vm.perluLokasiManual, isTrue);

      vm.mulaiPilihManual();
      vm.setDraftManual(const GeoPoint(latitude: -7.98, longitude: 112.63));
      vm.batalPilihManual();
      expect(vm.lokasi, isNull, reason: 'Batal tidak memakai titik draf');
      expect(rekomendasi.calls, isEmpty);

      vm.mulaiPilihManual();
      vm.setDraftManual(const GeoPoint(latitude: -7.9805, longitude: 112.6301));
      await vm.konfirmasiManual();
      expect(vm.sumber, SumberLokasi.manual);
      expect(rekomendasi.calls.single.lokasi.latitude, -7.9805);
      await vm.setRadius(500);
      expect(rekomendasi.calls.last.radius, 500);
    });
  });

  group('peta Flutter (widget)', () {
    late Directory cacheDir;
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

    setUp(() {
      // Cache tile flutter_map memakai path_provider (plugin native).
      cacheDir = Directory.systemTemp.createTempSync('kh_tiles_');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProvider, (_) async => cacheDir.path);
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null);
      try {
        cacheDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    Future<MapController> pumpMap(WidgetTester tester) async {
      // Lebar: font uji (Ahem) membuat teks atribusi OSM jauh lebih panjang.
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final deps = createTestDependencies();
      addTearDown(deps.dispose);
      await tester.pumpWidget(AppScope(dependencies: deps, child: const MaterialApp(home: TourMapPage())));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      return tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!;
    }

    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 1));
    }

    testWidgets('pinch dua jari memperbesar peta; tombol +/- mengubah zoom', (tester) async {
      final controller = await pumpMap(tester);
      final awal = controller.camera.zoom;
      final pusat = tester.getCenter(find.byType(FlutterMap));
      final a = await tester.startGesture(pusat - const Offset(30, 0), pointer: 1);
      final b = await tester.startGesture(pusat + const Offset(30, 0), pointer: 2);
      for (var i = 1; i <= 10; i++) {
        await a.moveTo(pusat - Offset(30.0 + i * 12, 0));
        await b.moveTo(pusat + Offset(30.0 + i * 12, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await tester.pump(const Duration(milliseconds: 500));
      final setelahPinch = controller.camera.zoom;
      expect(setelahPinch, greaterThan(awal + 0.5), reason: 'pinch-to-zoom aktif');

      await tester.tap(find.byTooltip('Perkecil'));
      await tester.pump();
      expect(controller.camera.zoom, closeTo(setelahPinch - 1, 0.01));
      await tester.tap(find.byTooltip('Perbesar'));
      await tester.pump();
      expect(controller.camera.zoom, closeTo(setelahPinch, 0.01));
      await unmount(tester);
    });

    testWidgets('pencarian menampilkan hasil yang bisa dipilih → kamera & kartu tempat; Batal menutup', (tester) async {
      final controller = await pumpMap(tester);
      final deps = AppScope.of(tester.element(find.byType(TourMapPage)));
      final target = deps.mapViewModel.places.last;

      await tester.enterText(find.byType(TextField).first, target.title);
      await tester.pump(const Duration(milliseconds: 400)); // debounce
      await tester.pump();
      expect(find.byKey(const ValueKey('panel-hasil-pencarian')), findsOneWidget);
      final hasil = find.byKey(ValueKey('hasil-tempat-${target.id}'));
      expect(hasil, findsOneWidget);

      await tester.tap(hasil);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('panel-hasil-pencarian')), findsNothing);
      expect(deps.mapViewModel.selectedPlace!.id, target.id);
      expect(controller.camera.center.latitude, closeTo(target.latitude!, 1e-6), reason: 'kamera diarahkan ke tempat');
      expect(find.text(target.title), findsWidgets);

      // Batal pencarian: kosongkan & tutup panel.
      await tester.enterText(find.byType(TextField).first, 'zzzz-tidak-ada');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.byKey(const ValueKey('pencarian-kosong')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('batal-pencarian')));
      await tester.pump();
      expect(find.byKey(const ValueKey('panel-hasil-pencarian')), findsNothing);
      expect(deps.mapViewModel.searchQuery, isEmpty);
      await unmount(tester);
    });
  
    testWidgets('entry point AI (ikon ✨ AI Tour Guide) hanya membuka Rekomendasi AI Terdekat — tanpa Tanya AI', (tester) async {
      await pumpMap(tester);
      final fab = find.byTooltip('Rekomendasi AI tempat terdekat');
      expect(fab, findsOneWidget);
      expect(find.descendant(of: fab, matching: find.byIcon(Icons.auto_awesome)), findsOneWidget, reason: 'ikon AI Tour Guide dipertahankan');
      expect(find.byTooltip('Asisten AI: rekomendasi terdekat & tanya AI'), findsNothing);
      await tester.tap(fab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(NearbyRecommendationPage), findsOneWidget);
      expect(find.text('Rekomendasi AI Terdekat'), findsOneWidget);
      expect(find.text('Tanya AI'), findsNothing);
      expect(find.byKey(const ValueKey('input-tanya-ai')), findsNothing);
      expect(find.text('AI Tour Guide Kayutangan'), findsNothing);
      await unmount(tester);
    });
  });
}
