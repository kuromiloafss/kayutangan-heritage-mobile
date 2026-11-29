// Screenshot bukti tampilan Beranda (Kategori Jelajah) & Maps dengan emoji
// kategori dari data backend. Dijalankan manual:
//   flutter test test/screenshots --dart-define=SCREENSHOT=true
// Hasil PNG: build/screenshots/*.png. Font sungguhan (Roboto & Material Icons
// dari SDK Flutter) dimuat agar teks/ikon terbaca; tile peta tidak dimuat
// (tanpa jaringan di test) sehingga latar peta polos.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kayutangan_heritage/core/di/app_dependencies.dart';
import 'package:kayutangan_heritage/core/di/app_scope.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/core/routing/app_router.dart';
import 'package:kayutangan_heritage/core/theme/app_theme.dart';
import 'package:kayutangan_heritage/features/home/presentation/views/home_page.dart';

import '../helpers/fakes.dart';

const _aktif = bool.fromEnvironment('SCREENSHOT');

// Kategori = data DB utama + kategori baru yang dibuat admin lewat Web Admin.
final _kategori = [
  {'id': 1, 'nama_kategori': 'Kuliner', 'icon_kategori': '\u{1F37D}\u{FE0F}', 'jumlah_tempat': 1},
  {'id': 2, 'nama_kategori': 'Cafe', 'icon_kategori': '\u2615', 'jumlah_tempat': 1},
  {'id': 3, 'nama_kategori': 'Spot Foto', 'icon_kategori': '\u{1F4F7}', 'jumlah_tempat': 1},
  {'id': 4, 'nama_kategori': 'Toilet', 'icon_kategori': '\u{1F6BB}', 'jumlah_tempat': 1},
  {'id': 5, 'nama_kategori': 'Masjid', 'icon_kategori': '\u{1F54C}', 'jumlah_tempat': 1},
  {'id': 6, 'nama_kategori': 'Taman', 'icon_kategori': '\u{1F333}', 'jumlah_tempat': 1},
];

Map<String, dynamic> _tempat(int id, int kategori, String nama, double lat, double lng) {
  final k = _kategori.firstWhere((x) => x['id'] == kategori);
  return {
    'id': id,
    'kategori_id': kategori,
    'nama_kategori': k['nama_kategori'],
    'icon_kategori': k['icon_kategori'],
    'nama_tempat': nama,
    'deskripsi': nama,
    'latitude': lat,
    'longitude': lng,
    'rating_rata': 4.5,
    'status_operasional': {'status': 'buka', 'label': 'Buka', 'keterangan': 'Buka hingga 21:00'},
  };
}

final _tempatList = [
  // Di sekitar posisi pengguna (FakeLocationService: -7.9780, 112.6300).
  _tempat(11, 1, 'Toko Oen', -7.9768, 112.6290),
  _tempat(12, 2, 'Kopi Lonceng', -7.9773, 112.6312),
  _tempat(13, 3, 'Lorong Mural', -7.9786, 112.6290),
  _tempat(14, 4, 'Toilet Umum', -7.9772, 112.6293),
  _tempat(15, 5, 'Masjid Agung', -7.9798, 112.6300),
  _tempat(16, 6, 'Taman Kayutangan', -7.9762, 112.6301),
];

http.Response _ok(Object? data) => http.Response(jsonEncode({'success': true, 'message': 'OK', 'data': data}), 200,
    headers: {'content-type': 'application/json; charset=utf-8'});

Future<http.Response> _backend(http.Request r) async {
  final path = r.url.path.replaceFirst('/api', '');
  final user = {'id': 7, 'nama_lengkap': 'Nina', 'email': 'nina@example.com', 'nomor_telepon': '081234567890', 'role': 'pengunjung'};
  if (path == '/auth/login') return _ok({'token': 'jwt-uji', 'user': user});
  if (path == '/auth/me') return _ok(user);
  if (path == '/kategori') return _ok(_kategori);
  if (path == '/tempat') return _ok(_tempatList);
  if (path == '/tiket/cek-akses') return _ok({'akses': true, 'kode_tiket': 'KH-1', 'tanggal_hari_ini': '2026-12-01', 'tiket_berikutnya': null});
  return http.Response(jsonEncode({'success': false, 'message': 'x', 'error': {'code': 'NOT_FOUND'}}), 404);
}

Future<void> _muatFont() async {
  const dir = 'C:/flutter/bin/cache/artifacts/material_fonts';
  Future<ByteData> f(String name) async => ByteData.sublistView(await File('$dir/$name').readAsBytes());
  for (final family in ['Poppins', 'Roboto']) {
    final loader = FontLoader(family)
      ..addFont(f('roboto-regular.ttf'))
      ..addFont(f('roboto-medium.ttf'))
      ..addFont(f('roboto-bold.ttf'));
    await loader.load();
  }
  await (FontLoader('MaterialIcons')..addFont(f('materialicons-regular.otf'))).load();
}

Future<void> _simpan(WidgetTester tester, GlobalKey key, String nama) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/screenshots/$nama.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

Future<void> _tunggu(WidgetTester tester, {int kali = 12}) async {
  for (var i = 0; i < kali; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Muat semua gambar emoji kategori agar tampil di screenshot.
Future<void> _precacheEmoji(WidgetTester tester) async {
  final ctx = tester.element(find.byType(HomePage));
  await tester.runAsync(() async {
    for (final k in _kategori) {
      final runes = (k['icon_kategori']! as String).runes.where((c) => c != 0xFE0F).map((c) => c.toRadixString(16)).join('_');
      // ignore: use_build_context_synchronously
      await precacheImage(AssetImage('images/emoji/$runes.png'), ctx);
    }
  });
}

void main() {
  testWidgets('screenshot Beranda & Maps (emoji kategori)', (tester) async {
    AppLanguage.currentLocale.value = 'id';
    // Bayangan asli (default test menggambar bayangan sebagai garis hitam).
    debugDisableShadows = false;
    debugPrint('LANGKAH 1');
    await tester.runAsync(_muatFont);
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cacheDir = Directory.systemTemp.createTempSync('kh_tiles_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => cacheDir.path);

    final deps = createApiTestDependencies(httpClient: MockClient(_backend));
    addTearDown(deps.dispose);
    debugPrint('LANGKAH 2');
    await tester.runAsync(() => deps.authViewModel.login(identifier: 'nina@example.com', password: 'rahasia123', languageCode: 'id'));
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: AppScope(
        dependencies: deps,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const HomePage(),
          onGenerateRoute: AppRouter(sessionStore: deps.sessionStore).onGenerateRoute,
        ),
      ),
    ));
    debugPrint('LANGKAH 3');
    await _tunggu(tester);
    debugPrint('LANGKAH 4');
    await _precacheEmoji(tester);
    await _tunggu(tester, kali: 4);
    debugPrint('LANGKAH 5');
    await _simpan(tester, key, '1_beranda_kategori_jelajah');

    deps.homeTab.value = HomeTab.map;
    await _tunggu(tester, kali: 20);
    await _simpan(tester, key, '2_maps_marker_filter');

    // Pilih tempat -> kartu tempat dengan chip kategori.
    deps.mapViewModel.selectPlace(deps.mapViewModel.places.firstWhere((p) => p.title == 'Masjid Agung'));
    await _tunggu(tester, kali: 6);
    await _simpan(tester, key, '3_maps_tempat_terpilih');

    // Filter kategori Toilet (legenda/filter memakai emoji & warna yang sama).
    deps.mapViewModel.selectCategory('4');
    await _tunggu(tester, kali: 6);
    await _simpan(tester, key, '4_maps_filter_toilet');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    debugDisableShadows = true;
  }, skip: !_aktif);
}
