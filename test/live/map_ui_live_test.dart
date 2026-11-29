// Uji UI peta Flutter (TourMapPage asli) terhadap backend-utama SUNGGUHAN
// melalui HTTP nyata. Dijalankan oleh `node e2e/run.js flutter` setelah suite
// web membuat kategori & lokasi lewat dashboard admin.
//
// Dilewati kecuali LIVE_API_BASE_URL diisi.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kayutangan_heritage/core/config/app_config.dart';
import 'package:kayutangan_heritage/core/di/app_dependencies.dart';
import 'package:kayutangan_heritage/core/di/app_scope.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/core/services/notification_service.dart';
import 'package:kayutangan_heritage/core/storage/preferences_storage.dart';
import 'package:kayutangan_heritage/core/storage/secure_storage.dart';
import 'package:kayutangan_heritage/features/map/presentation/components/route_info_bar.dart';
import 'package:kayutangan_heritage/features/map/presentation/views/tour_map_page.dart';

import '../helpers/fakes.dart';

const _baseUrl = String.fromEnvironment('LIVE_API_BASE_URL');
const _email = String.fromEnvironment('LIVE_ADMIN_EMAIL');
const _password = String.fromEnvironment('LIVE_ADMIN_PASSWORD');
const _place = String.fromEnvironment('LIVE_EXPECT_PLACE');
const _category = String.fromEnvironment('LIVE_EXPECT_CATEGORY');
const _lat = String.fromEnvironment('LIVE_EXPECT_LAT');
const _lng = String.fromEnvironment('LIVE_EXPECT_LNG');
const _geometryPoints = int.fromEnvironment('LIVE_EXPECT_GEOMETRY');
const _distance = int.fromEnvironment('LIVE_EXPECT_DISTANCE');
const _duration = int.fromEnvironment('LIVE_EXPECT_DURATION');
const _routingControl = String.fromEnvironment('LIVE_ROUTING_CONTROL');
const _status = String.fromEnvironment('LIVE_EXPECT_STATUS');

void main() {
  final skip = _baseUrl.isEmpty ? 'LIVE_API_BASE_URL tidak diisi' : null;

  testWidgets('peta Flutter menampilkan data admin & rute mengikuti jalan', (tester) async {
    HttpOverrides.global = null; // izinkan HTTP sungguhan di lingkungan test
    AppLanguage.currentLocale.value = 'id';
    final semantics = tester.ensureSemantics();
    // Cache tile bawaan flutter_map membutuhkan path_provider (plugin native
    // yang tidak ada di lingkungan test): arahkan ke folder sementara.
    final cacheDir = Directory.systemTemp.createTempSync('kh_tile_cache_');
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, (_) async => cacheDir.path);
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null);
      try {
        cacheDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    final deps = AppDependencies.create(
      config: const AppConfig(
        apiBaseUrl: _baseUrl,
        useMockData: false,
        enablePushNotification: false,
        mockAdminEmail: '',
        requestTimeout: Duration(seconds: 20),
      ),
      secureStorage: InMemorySecureStorage(),
      preferences: InMemoryPreferencesStorage(),
      // GPS pengguna di sekitar Kayutangan.
      locationService: FakeLocationService(position: (latitude: -7.9832, longitude: 112.6315)),
      cameraService: FakeCameraService(),
      notificationService: const DisabledNotificationService(),
    );
    addTearDown(deps.dispose);
    final vm = deps.mapViewModel;

    Future<void> waitFor(bool Function() done, String what) async {
      for (var i = 0; i < 200; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
        if (done()) return;
      }
      fail('Timeout menunggu: $what');
    }

    final loggedIn = await tester.runAsync(
      () => deps.authViewModel.login(identifier: _email, password: _password, languageCode: 'id'),
    );
    expect(loggedIn, isTrue, reason: 'login ke backend sungguhan');

    // Layar cukup besar agar seluruh area Kayutangan terlihat (flutter_map
    // tidak membangun marker di luar area pandang).
    await tester.binding.setSurfaceSize(const Size(1600, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      AppScope(dependencies: deps, child: const MaterialApp(home: TourMapPage())),
    );
    await waitFor(() => vm.places.isNotEmpty && !vm.isRefreshing, 'data peta dari backend');

    // 1-3, 6: lokasi dari admin tampil di peta pada koordinat terbaru.
    final place = vm.places.firstWhere((p) => p.title == _place, orElse: () => fail('Lokasi "$_place" tidak ada di peta Flutter'));
    expect(place.latitude, closeTo(double.parse(_lat), 1e-7));
    expect(place.longitude, closeTo(double.parse(_lng), 1e-7));
    expect(find.bySemanticsLabel(_place), findsOneWidget, reason: 'marker lokasi tampil di peta');

    // 7-9: kategori baru dari admin tampil di filter & memfilter lokasi.
    final chip = find.widgetWithText(FilterChip, _category);
    expect(chip, findsOneWidget, reason: 'kategori baru muncul di filter peta');
    await tester.tap(chip);
    await tester.pump();
    expect(vm.filteredPlaces.map((p) => p.title), contains(_place));
    expect(vm.filteredPlaces.every((p) => p.categoryName == _category), isTrue);

    // 10-12: rute dari lokasi pengguna ke tempat mengikuti jalan.
    await tester.tap(find.bySemanticsLabel(_place));
    await tester.pump();
    await tester.tap(find.byTooltip('Rute ke sini'));
    await waitFor(() => vm.roadRoute != null || vm.routingError != null, 'hasil routing');
    expect(vm.routingError, isNull);
    expect(vm.roadRoutePoints, hasLength(_geometryPoints), reason: 'seluruh geometri jalan, bukan 2 titik');
    final polylines = tester.widgetList<PolylineLayer>(find.byType(PolylineLayer));
    expect(
      polylines.expand((layer) => layer.polylines).any((line) => line.points.length == _geometryPoints),
      isTrue,
      reason: 'polyline di peta = geometri routing',
    );
    final summary = '${RouteInfoBar.formatDistance(_distance)} • ${RouteInfoBar.formatDuration(_duration)}';
    expect(find.text(summary), findsOneWidget, reason: 'jarak & waktu dari Routing API');

    // 13: error routing ditangani (rute tidak ditemukan) tanpa garis lurus.
    await tester.runAsync(() => http.post(Uri.parse('$_routingControl/fail')));
    await tester.tap(find.byTooltip('Kendaraan'));
    await waitFor(() => vm.routingError != null, 'error routing');
    expect(vm.roadRoutePoints, isEmpty);
    expect(find.textContaining('tidak ditemukan'), findsOneWidget);
    await tester.runAsync(() => http.post(Uri.parse('$_routingControl/ok')));
    await tester.tap(find.text('Coba lagi'));
    await waitFor(() => vm.roadRoute != null, 'routing pulih');

    // Sinkronisasi: perubahan dari admin terlihat setelah refresh peta.
    final adminLogin = await tester.runAsync(() => http.post(
          Uri.parse('$_baseUrl/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'identifier': _email, 'kata_sandi': _password}),
        ));
    final token = jsonDecode(adminLogin!.body)['data']['token'];
    final moved = await tester.runAsync(() => http.put(
          Uri.parse('$_baseUrl/admin/tempat/${place.id}'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({
            'nama_tempat': '$_place (diperbarui)',
            'kategori_id': int.parse(place.categoryKey),
            'deskripsi': 'Diperbarui admin',
            'latitude': -7.98301,
            'longitude': 112.63101,
            'status': 'Aktif',
          }),
        ));
    expect(moved!.statusCode, 200, reason: moved.body);
    await tester.tap(find.byTooltip('Muat ulang peta'));
    await waitFor(() => vm.places.any((p) => p.title == '$_place (diperbarui)'), 'data terbaru setelah refresh');
    final updated = vm.places.firstWhere((p) => p.id == place.id);
    expect(updated.latitude, closeTo(-7.98301, 1e-7));
    expect(find.bySemanticsLabel('$_place (diperbarui)'), findsOneWidget);
    // Rute aktif ikut dihitung ulang ke koordinat terbaru setelah refresh.
    await waitFor(() => !vm.isRouting && vm.roadRoute != null, 'rute dihitung ulang ke koordinat baru');
    expect(vm.roadRoutePoints.last.latitude, closeTo(-7.98301, 1e-7));

    // Jam operasional yang diatur admin di browser terbaca di Flutter.
    final jadwal = updated.jadwal!;
    expect(jadwal.untukHari(7)!.tutup, isTrue, reason: 'Minggu tutup (diatur di web)');
    expect(jadwal.untukHari(6)!.buka24Jam, isTrue, reason: 'Sabtu 24 jam (diatur di web)');
    expect(jadwal.untukHari(5)!.lewatTengahMalam, isTrue);
    expect(const ['Buka', 'Akan Tutup', 'Tutup'], contains(updated.statusOperasional!.label));
    if (_status.isNotEmpty) expect(updated.statusOperasional!.label, isNotEmpty);

    // Tombol Batal rute: petunjuk arah berhenti, data tempat tetap.
    await tester.tap(find.byKey(const ValueKey('batal-rute')));
    await tester.pump();
    expect(vm.hasActiveRoute, isFalse);
    expect(vm.roadRoutePoints, isEmpty);
    expect(vm.places.any((p) => p.id == place.id), isTrue);

    // Zoom lewat tombol (pinch diuji di widget test).
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!;
    await tester.tap(find.byTooltip('Perkecil'));
    await tester.pump();
    final zoomAwal = map.camera.zoom;
    await tester.tap(find.byTooltip('Perbesar'));
    await tester.pump();
    expect(map.camera.zoom, closeTo(zoomAwal + 1, 0.01));

    // Pencarian ke Backend Utama: hasil dapat dipilih → kamera & kartu tempat.
    await tester.enterText(find.byType(TextField).first, '$_place (diperbarui)');
    await tester.pump(const Duration(milliseconds: 400)); // lewati jeda debounce (waktu tiruan)
    final hasil = find.byKey(ValueKey('hasil-tempat-${place.id}'));
    await waitFor(() => hasil.evaluate().isNotEmpty, 'hasil pencarian dari backend');
    await tester.tap(hasil);
    await tester.pump();
    expect(vm.selectedPlace!.id, place.id);
    expect(map.camera.center.latitude, closeTo(-7.98301, 1e-6));
    expect(find.byKey(const ValueKey('panel-hasil-pencarian')), findsNothing);

    // Entry point AI (ikon ✨ AI Tour Guide) → Rekomendasi AI Terdekat saja (tanpa Tanya AI).
    expect(find.byTooltip('Asisten AI: rekomendasi terdekat & tanya AI'), findsNothing);
    await tester.tap(find.byTooltip('Rekomendasi AI tempat terdekat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Tanya AI'), findsNothing);
    bool adaKartu() => find.byWidgetPredicate((w) => w is Card && w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('rekomendasi-')).evaluate().isNotEmpty;
    await waitFor(adaKartu, 'kartu rekomendasi AI');
    expect(find.textContaining('(dipilih AI)'), findsOneWidget, reason: 'diproses AI Service → Gemini (tiruan)');

    final kartu = find.byWidgetPredicate((w) => w is Card && w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('rekomendasi-')).first;
    final idRekomendasi = (tester.widget<Card>(kartu).key! as ValueKey<String>).value.substring('rekomendasi-'.length);
    await tester.tap(find.descendant(of: kartu, matching: find.text('Petunjuk Arah')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await waitFor(() => !vm.isRouting && vm.roadRoute != null, 'rute ke tempat rekomendasi');
    expect(vm.selectedPlace!.id, idRekomendasi);
    expect(vm.hasActiveRoute, isTrue);

    // Bongkar halaman, tutup koneksi HTTP keep-alive (timer idle-nya dibuat
    // di zona test), lalu biarkan timer internal flutter_map selesai.
    await tester.pumpWidget(const SizedBox.shrink());
    deps.apiClient?.close();
    // Timer satu-kali yang tersisa (mis. batas waktu request 20 dtk yang
    // dibuat di zona test) dihabiskan dengan memajukan waktu tiruan.
    await tester.pump(const Duration(minutes: 1));
    semantics.dispose();
  }, skip: skip != null, timeout: const Timeout(Duration(minutes: 3)));
}
