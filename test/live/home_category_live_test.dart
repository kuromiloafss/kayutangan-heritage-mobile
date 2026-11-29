// Navigasi kategori di Beranda terhadap backend-utama SUNGGUHAN:
// kategori (dari admin web) → daftar tempat sesuai kategori → detail tempat;
// kategori kosong → empty state; kategori baru dari admin langsung bisa dipakai.
// Dijalankan oleh `node e2e/run.js flutter`. Dilewati tanpa LIVE_API_BASE_URL.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kayutangan_heritage/core/config/app_config.dart';
import 'package:kayutangan_heritage/core/di/app_dependencies.dart';
import 'package:kayutangan_heritage/core/di/app_scope.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/core/routing/app_router.dart';
import 'package:kayutangan_heritage/core/services/notification_service.dart';
import 'package:kayutangan_heritage/core/storage/preferences_storage.dart';
import 'package:kayutangan_heritage/core/storage/secure_storage.dart';
import 'package:kayutangan_heritage/features/category/presentation/components/place_card.dart';
import 'package:kayutangan_heritage/features/category/presentation/views/category_detail_page.dart';
import 'package:kayutangan_heritage/features/category/presentation/views/place_detail_page.dart';
import 'package:kayutangan_heritage/features/home/presentation/views/home_page.dart';

import '../helpers/fakes.dart';

const _baseUrl = String.fromEnvironment('LIVE_API_BASE_URL');
const _email = String.fromEnvironment('LIVE_ADMIN_EMAIL');
const _password = String.fromEnvironment('LIVE_ADMIN_PASSWORD');
const _place = String.fromEnvironment('LIVE_EXPECT_PLACE');
const _category = String.fromEnvironment('LIVE_EXPECT_CATEGORY');

void main() {
  testWidgets('beranda: kategori → daftar tempat → detail; kategori kosong & kategori baru', (tester) async {
    HttpOverrides.global = null;
    AppLanguage.currentLocale.value = 'id';
    final cacheDir = Directory.systemTemp.createTempSync('kh_cat_cache_');
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, (_) async => cacheDir.path);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null));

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
      locationService: FakeLocationService(),
      cameraService: FakeCameraService(),
      notificationService: const DisabledNotificationService(),
    );
    addTearDown(deps.dispose);

    Future<void> waitFor(bool Function() done, String what) async {
      for (var i = 0; i < 200; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
        if (done()) return;
      }
      fail('Timeout menunggu: $what');
    }

    expect(
      await tester.runAsync(() => deps.authViewModel.login(identifier: _email, password: _password, languageCode: 'id')),
      isTrue,
    );
    await tester.binding.setSurfaceSize(const Size(1200, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          home: const HomePage(),
          onGenerateRoute: AppRouter(sessionStore: deps.sessionStore).onGenerateRoute,
        ),
      ),
    );

    // 1-2. Pilih kategori (dibuat admin di web) → tempat kategori itu muncul.
    final tile = find.text(_category);
    await waitFor(() => tile.evaluate().isNotEmpty, 'kategori "$_category" di beranda');
    await tester.tap(tile.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CategoryDetailPage), findsOneWidget);
    await waitFor(() => find.byType(PlaceCard).evaluate().isNotEmpty, 'daftar tempat kategori');
    final kartu = find.widgetWithText(PlaceCard, _place, skipOffstage: false);
    final kartuDiperbarui = find.ancestor(of: find.textContaining(_place), matching: find.byType(PlaceCard));
    expect(kartu.evaluate().isNotEmpty || kartuDiperbarui.evaluate().isNotEmpty, isTrue, reason: 'tempat dari kategori ini tampil');
    final semuaKartu = tester.widgetList<PlaceCard>(find.byType(PlaceCard)).toList();
    expect(semuaKartu.every((c) => c.item.categoryName == _category), isTrue, reason: 'hanya tempat berkategori ini');

    // 3-4. Pilih tempat → halaman detail.
    await tester.tap(find.descendant(of: kartuDiperbarui.first, matching: find.text('Selengkapnya')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await waitFor(() => find.byType(PlaceDetailPage).evaluate().isNotEmpty && find.textContaining(_place).evaluate().isNotEmpty, 'detail tempat');

    // Kembali ke beranda.
    Navigator.of(tester.element(find.byType(PlaceDetailPage))).popUntil((route) => route.isFirst);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // 5-6. Admin menambah kategori baru (tanpa tempat) → muncul & empty state.
    final login = await tester.runAsync(() => http.post(
          Uri.parse('$_baseUrl/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'identifier': _email, 'kata_sandi': _password}),
        ));
    final token = jsonDecode(login!.body)['data']['token'];
    final namaBaru = 'Kategori Baru ${DateTime.now().millisecondsSinceEpoch % 100000}';
    final dibuat = await tester.runAsync(() => http.post(
          Uri.parse('$_baseUrl/admin/kategori'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({'nama_kategori': namaBaru, 'icon_kategori': '🆕'}),
        ));
    expect(dibuat!.statusCode, 201, reason: dibuat.body);
    // Sama seperti pull-to-refresh / kembali ke tab Beranda: dipicu dari zona
    // widget lalu di-pump sambil menunggu (respons lain yang masih tertunda di
    // zona test ikut diproses, tidak menahan koneksi).
    final muat = deps.homeViewModel.ambilDataKategori(force: true);
    await tester.pump();
    final tileBaru = find.text(namaBaru);
    await waitFor(() => tileBaru.evaluate().isNotEmpty, 'kategori baru dari admin');
    await muat;
    await tester.tap(tileBaru);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await waitFor(() => find.text('Belum ada tempat di kategori ini').evaluate().isNotEmpty, 'empty state kategori kosong');

    await tester.pumpWidget(const SizedBox.shrink());
    deps.apiClient?.close();
    await tester.pump(const Duration(minutes: 1));
    try {
      cacheDir.deleteSync(recursive: true);
    } catch (_) {}
  }, skip: _baseUrl.isEmpty, timeout: const Timeout(Duration(minutes: 3)));
}
